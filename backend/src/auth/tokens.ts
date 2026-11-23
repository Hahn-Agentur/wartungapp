import crypto from 'node:crypto';

import jwt from 'jsonwebtoken';

import { env } from '../config/env.js';
import type { Benutzer, Rolle } from './types.js';

interface TokenInhalt {
  sub: string;
  name: string;
  email: string;
  rolle: Rolle;
}

export function erzeugeAccessToken(benutzer: Benutzer): string {
  return jwt.sign(
    {
      name: benutzer.name,
      email: benutzer.email,
      rolle: benutzer.rolle,
    },
    env.JWT_SECRET,
    {
      subject: benutzer.id,
      expiresIn: env.JWT_ACCESS_SECONDS,
    },
  );
}

export function pruefeAccessToken(token: string): Benutzer {
  const inhalt = jwt.verify(token, env.JWT_SECRET);

  if (
    typeof inhalt !== 'object' ||
    inhalt === null ||
    typeof inhalt.sub !== 'string' ||
    typeof inhalt.name !== 'string' ||
    typeof inhalt.email !== 'string' ||
    (inhalt.rolle !== 'admin' && inhalt.rolle !== 'techniker')
  ) {
    throw new Error('Ungültiges Token');
  }

  return {
    id: inhalt.sub,
    name: inhalt.name,
    email: inhalt.email,
    rolle: inhalt.rolle,
  };
}

export function erzeugeRefreshToken(): string {
  return crypto.randomBytes(32).toString('hex');
}

export function hashToken(token: string): string {
  return crypto.createHash('sha256').update(token).digest('hex');
}
