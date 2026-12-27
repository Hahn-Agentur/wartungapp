/**
 * Ermittelt den Bildtyp anhand der Magic Bytes (Dateisignatur) statt anhand
 * des vom Client gemeldeten MIME-Typs oder der Dateiendung. Diese sind
 * fälschbar; die Signatur nicht.
 */

export interface BildTyp {
  /** Kanonischer MIME-Typ, z. B. `image/jpeg`. */
  mimeTyp: string;
  /** Kanonische Dateiendung, z. B. `.jpg`. */
  endung: string;
}

const PNG_SIGNATUR = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];

/** ISO-BMFF-Brands, die HEIC/HEIF kennzeichnen. */
const HEIC_BRANDS = new Set([
  'heic',
  'heix',
  'heim',
  'heis',
  'hevc',
  'hevx',
  'hevm',
  'hevs',
  'mif1',
  'msf1',
]);

/**
 * Erkennt JPEG, PNG, WebP und HEIC/HEIF. Liefert `null`, wenn die Signatur
 * nicht passt (oder die Datei zu kurz ist).
 */
export function erkenneBildTyp(buffer: Buffer): BildTyp | null {
  if (buffer.length < 12) return null;

  // JPEG: FF D8 FF
  if (buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
    return { mimeTyp: 'image/jpeg', endung: '.jpg' };
  }

  // PNG: feste 8-Byte-Signatur
  if (PNG_SIGNATUR.every((wert, index) => buffer[index] === wert)) {
    return { mimeTyp: 'image/png', endung: '.png' };
  }

  // WebP: "RIFF" .... "WEBP"
  if (
    buffer.toString('ascii', 0, 4) === 'RIFF' &&
    buffer.toString('ascii', 8, 12) === 'WEBP'
  ) {
    return { mimeTyp: 'image/webp', endung: '.webp' };
  }

  // HEIC/HEIF (ISO-BMFF): "ftyp" an Position 4 + bekannter Brand.
  if (buffer.toString('ascii', 4, 8) === 'ftyp') {
    const brand = buffer.toString('ascii', 8, 12);
    if (HEIC_BRANDS.has(brand)) {
      return { mimeTyp: 'image/heic', endung: '.heic' };
    }
  }

  return null;
}
