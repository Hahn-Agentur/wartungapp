import bcrypt from 'bcryptjs';
import { Router, type RequestHandler } from 'express';
import { z } from 'zod';

import { aktuellerBenutzer, requireRole } from '../auth/middleware.js';
import {
  erzeugeAccessToken,
  erzeugeRefreshToken,
  hashToken,
} from '../auth/tokens.js';
import type { Benutzer, Rolle } from '../auth/types.js';
import { env } from '../config/env.js';
import type { Database } from '../db/pool.js';
import {
  asyncHandler,
  HttpError,
  istDatenbankFehler,
  validiere,
} from '../lib/http.js';

interface BenutzerZeile {
  id: string;
  name: string;
  email: string;
  rolle: Rolle;
  passwort_hash: string;
  aktiv: boolean;
}

const loginSchema = z.object({
  email: z.string().email(),
  passwort: z.string().min(1),
});

const refreshSchema = z.object({
  refreshToken: z.string().min(1),
});

const benutzerAnlegenSchema = z.object({
  name: z.string().trim().min(1),
  email: z.string().email(),
  passwort: z.string().min(8),
  rolle: z.enum(['admin', 'techniker']),
});

const benutzerAendernSchema = z.object({
  name: z.string().trim().min(1).optional(),
  passwort: z.string().min(8).optional(),
  rolle: z.enum(['admin', 'techniker']).optional(),
  aktiv: z.boolean().optional(),
});

function oeffentlich(zeile: BenutzerZeile): Benutzer {
  return {
    id: zeile.id,
    name: zeile.name,
    email: zeile.email,
    rolle: zeile.rolle,
  };
}

async function stelleTokensAus(
  db: Database,
  benutzer: Benutzer,
): Promise<{ accessToken: string; refreshToken: string }> {
  const accessToken = erzeugeAccessToken(benutzer);
  const refreshToken = erzeugeRefreshToken();
  const laeuftAb = new Date(
    Date.now() + env.REFRESH_TOKEN_DAYS * 24 * 60 * 60 * 1000,
  );

  await db.query(
    `INSERT INTO app.refresh_tokens (benutzer_id, token_hash, laeuft_ab_am)
     VALUES ($1, $2, $3)`,
    [benutzer.id, hashToken(refreshToken), laeuftAb],
  );

  return { accessToken, refreshToken };
}

export function erzeugeAuthRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();

  router.post(
    '/api/auth/login',
    asyncHandler(async (req, res) => {
      const { email, passwort } = validiere(loginSchema, req.body);

      const { rows } = await db.query<BenutzerZeile>(
        `SELECT id, name, email, rolle, passwort_hash, aktiv
           FROM app.benutzer
          WHERE lower(email) = lower($1) AND aktiv = true`,
        [email],
      );
      const zeile = rows[0];

      const passwortOk = zeile
        ? await bcrypt.compare(passwort, zeile.passwort_hash)
        : false;

      if (!zeile || !passwortOk) {
        throw new HttpError(401, 'E-Mail oder Passwort ist falsch');
      }

      const benutzer = oeffentlich(zeile);
      const tokens = await stelleTokensAus(db, benutzer);

      res.json({ ...tokens, benutzer });
    }),
  );

  router.post(
    '/api/auth/refresh',
    asyncHandler(async (req, res) => {
      const { refreshToken } = validiere(refreshSchema, req.body);
      const tokenHash = hashToken(refreshToken);

      const { rows } = await db.query<BenutzerZeile & { token_id: string }>(
        `SELECT b.id, b.name, b.email, b.rolle, b.passwort_hash, b.aktiv,
                r.id AS token_id
           FROM app.refresh_tokens r
           JOIN app.benutzer b ON b.id = r.benutzer_id
          WHERE r.token_hash = $1
            AND r.widerrufen_am IS NULL
            AND r.laeuft_ab_am > now()
            AND b.aktiv = true`,
        [tokenHash],
      );
      const zeile = rows[0];

      if (!zeile) {
        throw new HttpError(401, 'Refresh-Token ist ungültig oder abgelaufen');
      }

      const benutzer = oeffentlich(zeile);
      const neuerRefreshToken = erzeugeRefreshToken();
      const laeuftAb = new Date(
        Date.now() + env.REFRESH_TOKEN_DAYS * 24 * 60 * 60 * 1000,
      );

      await db.transaction(async (tx) => {
        await tx.query(
          'UPDATE app.refresh_tokens SET widerrufen_am = now() WHERE id = $1',
          [zeile.token_id],
        );
        await tx.query(
          `INSERT INTO app.refresh_tokens
             (benutzer_id, token_hash, laeuft_ab_am)
           VALUES ($1, $2, $3)`,
          [benutzer.id, hashToken(neuerRefreshToken), laeuftAb],
        );
      });

      res.json({
        accessToken: erzeugeAccessToken(benutzer),
        refreshToken: neuerRefreshToken,
        benutzer,
      });
    }),
  );

  router.post(
    '/api/auth/logout',
    auth,
    asyncHandler(async (req, res) => {
      const { refreshToken } = validiere(refreshSchema, req.body);

      await db.query(
        `UPDATE app.refresh_tokens
            SET widerrufen_am = now()
          WHERE token_hash = $1 AND widerrufen_am IS NULL`,
        [hashToken(refreshToken)],
      );

      res.status(204).end();
    }),
  );

  router.get(
    '/api/me',
    auth,
    asyncHandler(async (_req, res) => {
      res.json(aktuellerBenutzer(res));
    }),
  );

  // ----------------------------------------------------------
  // BENUTZERVERWALTUNG (nur Admin)
  // ----------------------------------------------------------

  router.get(
    '/api/benutzer',
    auth,
    requireRole('admin'),
    asyncHandler(async (_req, res) => {
      const { rows } = await db.query<
        Omit<BenutzerZeile, 'passwort_hash'>
      >(
        `SELECT id, name, email, rolle, aktiv
           FROM app.benutzer
          ORDER BY name`,
      );

      res.json(rows);
    }),
  );

  router.post(
    '/api/benutzer',
    auth,
    requireRole('admin'),
    asyncHandler(async (req, res) => {
      const eingabe = validiere(benutzerAnlegenSchema, req.body);
      const passwortHash = await bcrypt.hash(eingabe.passwort, 10);

      try {
        const { rows } = await db.query<BenutzerZeile>(
          `INSERT INTO app.benutzer (name, email, passwort_hash, rolle)
           VALUES ($1, $2, $3, $4)
           RETURNING id, name, email, rolle, passwort_hash, aktiv`,
          [eingabe.name, eingabe.email, passwortHash, eingabe.rolle],
        );

        res.status(201).json(oeffentlich(rows[0]!));
      } catch (fehler) {
        if (istDatenbankFehler(fehler, '23505')) {
          throw new HttpError(409, 'E-Mail ist bereits vergeben');
        }
        throw fehler;
      }
    }),
  );

  router.patch(
    '/api/benutzer/:id',
    auth,
    requireRole('admin'),
    asyncHandler(async (req, res) => {
      const id = validiere(z.string().uuid(), req.params.id);
      const eingabe = validiere(benutzerAendernSchema, req.body);
      const werte: unknown[] = [];
      const spalten: string[] = [];

      if (eingabe.name !== undefined) {
        werte.push(eingabe.name);
        spalten.push(`name = $${werte.length}`);
      }
      if (eingabe.rolle !== undefined) {
        werte.push(eingabe.rolle);
        spalten.push(`rolle = $${werte.length}`);
      }
      if (eingabe.aktiv !== undefined) {
        werte.push(eingabe.aktiv);
        spalten.push(`aktiv = $${werte.length}`);
      }
      if (eingabe.passwort !== undefined) {
        werte.push(await bcrypt.hash(eingabe.passwort, 10));
        spalten.push(`passwort_hash = $${werte.length}`);
      }

      if (spalten.length === 0) {
        throw new HttpError(400, 'Keine Änderungen angegeben');
      }

      werte.push(id);
      const { rows } = await db.query<BenutzerZeile>(
        `UPDATE app.benutzer
            SET ${spalten.join(', ')}, aktualisiert_am = now()
          WHERE id = $${werte.length}
          RETURNING id, name, email, rolle, passwort_hash, aktiv`,
        werte,
      );

      if (!rows[0]) {
        throw new HttpError(404, 'Benutzer nicht gefunden');
      }

      res.json(oeffentlich(rows[0]));
    }),
  );

  return router;
}
