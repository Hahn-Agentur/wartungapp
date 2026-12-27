import type { BildTyp } from './bild.js';

/**
 * Entfernt Bild-Metadaten (u. a. EXIF/GPS) serverseitig vor dem Speichern,
 * damit keine Standort-/Gerätedaten der Nutzer abgelegt werden.
 *
 * Unterstützt JPEG (APP1/APP13/COM), PNG (eXIf/tEXt/iTXt/zTXt/tIME) und
 * WebP (EXIF/XMP-Chunks, inkl. Anpassung der VP8X-Flags und RIFF-Größe).
 * Andere Formate (z. B. HEIC) werden unverändert zurückgegeben.
 *
 * Liefert bei unerwarteten/beschädigten Daten den Originalpuffer, damit
 * Uploads nie an der Bereinigung scheitern.
 */
export function entferneBildMetadaten(buffer: Buffer, typ: BildTyp): Buffer {
  switch (typ.mimeTyp) {
    case 'image/jpeg':
      return jpegOhneMetadaten(buffer);
    case 'image/png':
      return pngOhneMetadaten(buffer);
    case 'image/webp':
      return webpOhneMetadaten(buffer);
    default:
      return buffer;
  }
}

/** JPEG-Marker mit Metadaten: APP1 (EXIF/XMP), APP13 (IPTC), COM. */
const JPEG_ENTFERNEN = new Set([0xe1, 0xed, 0xfe]);

function istStandaloneMarker(marker: number): boolean {
  // TEM (0x01), RST0–RST7 sowie SOI haben kein Längenfeld.
  return marker === 0x01 || (marker >= 0xd0 && marker <= 0xd8);
}

function jpegOhneMetadaten(buffer: Buffer): Buffer {
  if (buffer.length < 4 || buffer[0] !== 0xff || buffer[1] !== 0xd8) {
    return buffer;
  }

  const teile: Buffer[] = [buffer.subarray(0, 2)];
  let pos = 2;

  while (pos + 1 < buffer.length) {
    if (buffer[pos] !== 0xff) {
      teile.push(buffer.subarray(pos));
      break;
    }

    const marker = buffer.readUInt8(pos + 1);

    // SOS (Bilddaten) oder EOI: ab hier unverändert übernehmen.
    if (marker === 0xda || marker === 0xd9) {
      teile.push(buffer.subarray(pos));
      break;
    }

    if (istStandaloneMarker(marker)) {
      teile.push(buffer.subarray(pos, pos + 2));
      pos += 2;
      continue;
    }

    if (pos + 4 > buffer.length) {
      teile.push(buffer.subarray(pos));
      break;
    }

    const laenge = buffer.readUInt16BE(pos + 2);
    const segmentEnde = pos + 2 + laenge;

    if (laenge < 2 || segmentEnde > buffer.length) {
      teile.push(buffer.subarray(pos));
      break;
    }

    if (!JPEG_ENTFERNEN.has(marker)) {
      teile.push(buffer.subarray(pos, segmentEnde));
    }

    pos = segmentEnde;
  }

  const ergebnis = Buffer.concat(teile);
  return ergebnis.length >= 4 && ergebnis[0] === 0xff && ergebnis[1] === 0xd8
    ? ergebnis
    : buffer;
}

const PNG_SIGNATUR = Buffer.from([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a,
]);

/** PNG-Chunks mit Metadaten/Zeitstempeln. */
const PNG_ENTFERNEN = new Set(['eXIf', 'tEXt', 'iTXt', 'zTXt', 'tIME']);

function pngOhneMetadaten(buffer: Buffer): Buffer {
  if (buffer.length < 8 || !buffer.subarray(0, 8).equals(PNG_SIGNATUR)) {
    return buffer;
  }

  const teile: Buffer[] = [buffer.subarray(0, 8)];
  let pos = 8;

  while (pos + 8 <= buffer.length) {
    const laenge = buffer.readUInt32BE(pos);
    const typName = buffer.toString('ascii', pos + 4, pos + 8);
    const chunkEnde = pos + 12 + laenge;

    if (chunkEnde > buffer.length) {
      teile.push(buffer.subarray(pos));
      break;
    }

    if (!PNG_ENTFERNEN.has(typName)) {
      teile.push(buffer.subarray(pos, chunkEnde));
    }

    pos = chunkEnde;
    if (typName === 'IEND') break;
  }

  const ergebnis = Buffer.concat(teile);
  return ergebnis.length >= 8 ? ergebnis : buffer;
}

function webpOhneMetadaten(buffer: Buffer): Buffer {
  if (
    buffer.length < 12 ||
    buffer.toString('ascii', 0, 4) !== 'RIFF' ||
    buffer.toString('ascii', 8, 12) !== 'WEBP'
  ) {
    return buffer;
  }

  const teile: Buffer[] = [];
  let pos = 12;

  while (pos + 8 <= buffer.length) {
    const vierCC = buffer.toString('ascii', pos, pos + 4);
    const laenge = buffer.readUInt32LE(pos + 4);
    const gepolstert = laenge + (laenge % 2);
    const chunkEnde = Math.min(pos + 8 + gepolstert, buffer.length);

    if (laenge + 8 > buffer.length - pos) {
      teile.push(buffer.subarray(pos));
      break;
    }

    if (vierCC === 'EXIF' || vierCC === 'XMP ') {
      // Metadaten verwerfen.
    } else if (vierCC === 'VP8X') {
      const kopie = Buffer.from(buffer.subarray(pos, chunkEnde));
      if (kopie.length >= 9) {
        // EXIF(0x08)/XMP(0x04)-Flags löschen, da die Chunks entfallen.
        kopie.writeUInt8(kopie.readUInt8(8) & ~0x0c, 8);
      }
      teile.push(kopie);
    } else {
      teile.push(buffer.subarray(pos, chunkEnde));
    }

    pos = chunkEnde;
  }

  if (teile.length === 0) return buffer;

  const inhalt = Buffer.concat(teile);
  const gesamt = Buffer.alloc(12 + inhalt.length);
  gesamt.write('RIFF', 0, 'ascii');
  gesamt.writeUInt32LE(4 + inhalt.length, 4);
  gesamt.write('WEBP', 8, 'ascii');
  inhalt.copy(gesamt, 12);

  return gesamt;
}
