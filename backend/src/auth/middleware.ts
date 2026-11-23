import type { RequestHandler, Response } from 'express';

import type { Database } from '../db/pool.js';
import { asyncHandler, HttpError } from '../lib/http.js';
import { pruefeAccessToken } from './tokens.js';
import type { Benutzer, Rolle } from './types.js';

interface BenutzerZeile {
  id: string;
  name: string;
  email: string;
  rolle: Rolle;
}

export function aktuellerBenutzer(res: Response): Benutzer {
  const benutzer = (res.locals as { benutzer?: Benutzer }).benutzer;

  if (!benutzer) {
    throw new HttpError(401, 'Nicht authentifiziert');
  }

  return benutzer;
}

export function erzeugeAuthMiddleware(db: Database): RequestHandler {
  return asyncHandler(async (req, res, next) => {
    if ((res.locals as { benutzer?: Benutzer }).benutzer) {
      next();
      return;
    }

    const kopf = req.header('authorization');

    if (!kopf?.startsWith('Bearer ')) {
      throw new HttpError(401, 'Authorization-Header fehlt');
    }

    let tokenBenutzer: Benutzer;

    try {
      tokenBenutzer = pruefeAccessToken(kopf.slice('Bearer '.length));
    } catch {
      throw new HttpError(401, 'Ungültiges oder abgelaufenes Token');
    }

    const { rows } = await db.query<BenutzerZeile>(
      `SELECT id, name, email, rolle
         FROM app.benutzer
        WHERE id = $1 AND aktiv = true`,
      [tokenBenutzer.id],
    );

    const benutzer = rows[0];

    if (!benutzer) {
      throw new HttpError(401, 'Benutzer ist nicht (mehr) aktiv');
    }

    res.locals.benutzer = benutzer;
    next();
  });
}

export function requireRole(...rollen: Rolle[]): RequestHandler {
  return (_req, res, next) => {
    const benutzer = aktuellerBenutzer(res);

    if (!rollen.includes(benutzer.rolle)) {
      next(new HttpError(403, 'Fehlende Berechtigung'));
      return;
    }

    next();
  };
}
