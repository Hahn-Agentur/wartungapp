import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { Readable } from 'node:stream';

import type { Response } from 'express';

import { env } from '../config/env.js';
import { HttpError } from './http.js';

/** Speicher-Kennzeichen für Objekte im Supabase-Bucket. */
const STORAGE_PRAEFIX = 'fotos/';

function storageKonfiguriert(): boolean {
  return Boolean(env.SUPABASE_URL && env.SUPABASE_SERVICE_ROLE_KEY);
}

function objektUrl(key: string): string {
  const basis = env.SUPABASE_URL!.replace(/\/$/, '');
  const pfad = key.split('/').map(encodeURIComponent).join('/');
  const bucket = encodeURIComponent(env.SUPABASE_STORAGE_BUCKET);

  return `${basis}/storage/v1/object/${bucket}/${pfad}`;
}

function authHeaders(): Record<string, string> {
  return { Authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY}` };
}

function endungBereinigen(endung: string): string {
  return /^\.(jpe?g|png|webp|heic|heif)$/.test(endung) ? endung : '.jpg';
}

/**
 * Legt ein Foto ab. Ist Supabase Storage konfiguriert, wird es in den Bucket
 * gelegt und der Storage-Key (`fotos/...`) zurückgegeben; sonst lokal unter
 * `UPLOAD_DIR` gespeichert und der Dateipfad zurückgegeben.
 */
export async function speichereFoto(
  buffer: Buffer,
  mimeTyp: string,
  endung: string,
): Promise<string> {
  const dateiname = `${crypto.randomUUID()}${endungBereinigen(endung)}`;

  if (storageKonfiguriert()) {
    const key = `${STORAGE_PRAEFIX}${dateiname}`;
    const antwort = await fetch(objektUrl(key), {
      method: 'PUT',
      headers: {
        ...authHeaders(),
        'content-type': mimeTyp,
        'x-upsert': 'true',
      },
      body: buffer,
    });

    if (!antwort.ok) {
      const text = await antwort.text().catch(() => '');
      throw new HttpError(
        500,
        `Foto-Upload fehlgeschlagen: ${text || antwort.status}`,
      );
    }

    return key;
  }

  const verzeichnis = path.resolve(env.UPLOAD_DIR);
  await fs.promises.mkdir(verzeichnis, { recursive: true });

  const dateipfad = path.join(verzeichnis, dateiname);
  await fs.promises.writeFile(dateipfad, buffer);

  return dateipfad;
}

/** Entfernt ein Foto (best effort) aus Storage oder Dateisystem. */
export async function loescheFoto(pfad: string): Promise<void> {
  try {
    if (pfad.startsWith(STORAGE_PRAEFIX)) {
      if (!storageKonfiguriert()) return;

      await fetch(objektUrl(pfad), {
        method: 'DELETE',
        headers: authHeaders(),
      });
      return;
    }

    await fs.promises.rm(pfad, { force: true });
  } catch {
    // Aufräumen darf den eigentlichen Ablauf nicht blockieren.
  }
}

/** Liefert ein Foto an den Client (aus Storage oder Dateisystem). */
export async function sendeFoto(
  res: Response,
  pfad: string,
  mimeTyp: string,
): Promise<void> {
  res.type(mimeTyp);
  // Fotos sind unveränderlich (Dateiname enthält eine UUID) und privat.
  res.setHeader('Cache-Control', 'private, max-age=86400, immutable');

  if (pfad.startsWith(STORAGE_PRAEFIX)) {
    if (!storageKonfiguriert()) {
      throw new HttpError(404, 'Foto nicht gefunden');
    }

    const antwort = await fetch(objektUrl(pfad), { headers: authHeaders() });

    if (!antwort.ok || !antwort.body) {
      throw new HttpError(404, 'Foto nicht gefunden');
    }

    Readable.fromWeb(antwort.body as never).pipe(res);
    return;
  }

  await new Promise<void>((resolve, reject) => {
    res.sendFile(path.resolve(pfad), (fehler) => {
      if (fehler) reject(fehler);
      else resolve();
    });
  });
}