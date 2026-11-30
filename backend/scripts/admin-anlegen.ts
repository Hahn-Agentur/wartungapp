import bcrypt from 'bcryptjs';

import { env } from '../src/config/env.js';
import { createDatabase, createPool } from '../src/db/pool.js';

/**
 * Legt einen Admin-Benutzer an oder aktualisiert ihn (idempotent).
 *
 * Aufruf:
 *   ADMIN_EMAIL=admin@firma.de ADMIN_PASSWORT='...' ADMIN_NAME='Admin' \
 *     npm run admin:anlegen
 */
async function main(): Promise<void> {
  const email = (process.env.ADMIN_EMAIL ?? '').trim().toLowerCase();
  const passwort = process.env.ADMIN_PASSWORT ?? '';
  const name =
    (process.env.ADMIN_NAME ?? 'Administrator').trim() || 'Administrator';

  if (!email || !email.includes('@')) {
    throw new Error('ADMIN_EMAIL fehlt oder ist ungültig.');
  }

  if (passwort.length < 8) {
    throw new Error('ADMIN_PASSWORT muss mindestens 8 Zeichen haben.');
  }

  const pool = createPool(env.DATABASE_URL, {
    max: 2,
    ssl: env.DATABASE_SSL,
  });
  const db = createDatabase(pool);

  try {
    const passwortHash = await bcrypt.hash(passwort, 10);

    const vorhanden = await db.query<{ id: string }>(
      'SELECT id FROM app.benutzer WHERE lower(email) = $1',
      [email],
    );

    const bestehend = vorhanden.rows[0];

    if (bestehend) {
      await db.query(
        `UPDATE app.benutzer
            SET name = $1, passwort_hash = $2, rolle = 'admin', aktiv = true,
                aktualisiert_am = now()
          WHERE id = $3`,
        [name, passwortHash, bestehend.id],
      );
      console.log(`Admin aktualisiert: ${email}`);
      return;
    }

    await db.query(
      `INSERT INTO app.benutzer (name, email, passwort_hash, rolle, aktiv)
       VALUES ($1, $2, $3, 'admin', true)`,
      [name, email, passwortHash],
    );
    console.log(`Admin angelegt: ${email}`);
  } finally {
    await pool.end();
  }
}

main().catch((fehler: unknown) => {
  const nachricht = fehler instanceof Error ? fehler.message : String(fehler);
  console.error(`Fehler: ${nachricht}`);
  process.exitCode = 1;
});