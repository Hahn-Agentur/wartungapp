import { describe, expect, it } from 'vitest';

import { entferneBildMetadaten } from '../src/lib/bild-metadaten.js';

function jpegChunk(marker: number, daten: Buffer): Buffer {
  const kopf = Buffer.alloc(4);
  kopf[0] = 0xff;
  kopf[1] = marker;
  kopf.writeUInt16BE(daten.length + 2, 2);
  return Buffer.concat([kopf, daten]);
}

function jpegMitExif(): Buffer {
  const app0 = jpegChunk(0xe0, Buffer.from('JFIF\0\1\1\0\0\1\0\1\0\0', 'latin1'));
  const app1 = jpegChunk(
    0xe1,
    Buffer.concat([Buffer.from('Exif\0\0', 'latin1'), Buffer.from('GPS-KOORDINATEN')]),
  );
  const sos = Buffer.from([0xff, 0xda, 0x00, 0x02, 0x11, 0x22, 0xff, 0xd9]);

  return Buffer.concat([Buffer.from([0xff, 0xd8]), app0, app1, sos]);
}

function pngChunk(typ: string, daten: Buffer): Buffer {
  const kopf = Buffer.alloc(8);
  kopf.writeUInt32BE(daten.length, 0);
  kopf.write(typ, 4, 'ascii');
  return Buffer.concat([kopf, daten, Buffer.alloc(4)]);
}

function pngMitText(): Buffer {
  const signatur = Buffer.from([
    0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a,
  ]);

  return Buffer.concat([
    signatur,
    pngChunk('IHDR', Buffer.alloc(13)),
    pngChunk('tEXt', Buffer.from('Kommentar\0GPS', 'latin1')),
    pngChunk('IDAT', Buffer.from([1, 2, 3])),
    pngChunk('IEND', Buffer.alloc(0)),
  ]);
}

function webpChunk(vierCC: string, daten: Buffer): Buffer {
  const kopf = Buffer.alloc(8);
  kopf.write(vierCC, 0, 'ascii');
  kopf.writeUInt32LE(daten.length, 4);
  const polster = daten.length % 2 === 1 ? Buffer.alloc(1) : Buffer.alloc(0);
  return Buffer.concat([kopf, daten, polster]);
}

function webpMitExif(): Buffer {
  const vp8x = Buffer.alloc(10);
  vp8x[0] = 0x08; // EXIF-Flag gesetzt.

  const inhalt = Buffer.concat([
    webpChunk('VP8X', vp8x),
    webpChunk('EXIF', Buffer.from('GPS-DATEN')),
    webpChunk('VP8 ', Buffer.from([0, 1, 2, 3])),
  ]);

  const kopf = Buffer.alloc(12);
  kopf.write('RIFF', 0, 'ascii');
  kopf.writeUInt32LE(4 + inhalt.length, 4);
  kopf.write('WEBP', 8, 'ascii');

  return Buffer.concat([kopf, inhalt]);
}

const jpegTyp = { mimeTyp: 'image/jpeg', endung: '.jpg' };
const pngTyp = { mimeTyp: 'image/png', endung: '.png' };
const webpTyp = { mimeTyp: 'image/webp', endung: '.webp' };
const heicTyp = { mimeTyp: 'image/heic', endung: '.heic' };

describe('entferneBildMetadaten', () => {
  it('entfernt EXIF/APP1 aus JPEG und behält die Struktur', () => {
    const original = jpegMitExif();
    const bereinigt = entferneBildMetadaten(original, jpegTyp);

    expect(bereinigt.subarray(0, 2).equals(Buffer.from([0xff, 0xd8]))).toBe(
      true,
    );
    expect(bereinigt.includes(Buffer.from('Exif'))).toBe(false);
    expect(bereinigt.includes(Buffer.from('GPS-KOORDINATEN'))).toBe(false);
    // APP0 (JFIF) bleibt erhalten.
    expect(bereinigt.includes(Buffer.from('JFIF'))).toBe(true);
    // Scan-Beginn (SOS) bleibt erhalten.
    expect(bereinigt.includes(Buffer.from([0xff, 0xda]))).toBe(true);
    expect(bereinigt.length).toBeLessThan(original.length);
  });

  it('lässt ein JPEG ohne Metadaten unverändert', () => {
    const app0 = jpegChunk(0xe0, Buffer.from('JFIF\0', 'latin1'));
    const sos = Buffer.from([0xff, 0xda, 0x00, 0x02, 0xff, 0xd9]);
    const original = Buffer.concat([Buffer.from([0xff, 0xd8]), app0, sos]);

    expect(entferneBildMetadaten(original, jpegTyp).equals(original)).toBe(
      true,
    );
  });

  it('entfernt Text-Chunks aus PNG', () => {
    const bereinigt = entferneBildMetadaten(pngMitText(), pngTyp);

    expect(bereinigt.includes(Buffer.from('tEXt'))).toBe(false);
    expect(bereinigt.includes(Buffer.from('GPS'))).toBe(false);
    expect(bereinigt.includes(Buffer.from('IHDR'))).toBe(true);
    expect(bereinigt.includes(Buffer.from('IEND'))).toBe(true);
  });

  it('entfernt EXIF/XMP aus WebP und räumt die VP8X-Flags auf', () => {
    const original = webpMitExif();
    const bereinigt = entferneBildMetadaten(original, webpTyp);

    expect(bereinigt.toString('ascii', 0, 4)).toBe('RIFF');
    expect(bereinigt.toString('ascii', 8, 12)).toBe('WEBP');
    expect(bereinigt.includes(Buffer.from('EXIF'))).toBe(false);
    // VP8X-Flags: EXIF-Bit entfernt (Byte an Offset 12+8 = 20).
    expect(bereinigt[12 + 8]).toBe(0x00);
    // RIFF-Größenfeld stimmt mit der Dateigröße überein.
    expect(bereinigt.readUInt32LE(4)).toBe(bereinigt.length - 8);
  });

  it('lässt unbekannte Formate (HEIC) unverändert', () => {
    const daten = Buffer.from('ftypheic-irgendwas');
    expect(entferneBildMetadaten(daten, heicTyp).equals(daten)).toBe(true);
  });
});
