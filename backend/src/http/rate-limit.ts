import {
  ipKeyGenerator,
  rateLimit,
  type RateLimitRequestHandler,
  type Store,
} from 'express-rate-limit';
import type { Request, Response } from 'express';

import { env } from '../config/env.js';

export interface RateLimitConfig {
  globalWindowSeconds: number;
  globalMax: number;
  authWindowSeconds: number;
  authMax: number;
  refreshWindowSeconds: number;
  refreshMax: number;
  /** 'memory' (Standard, pro Instanz) oder 'postgres' (geteilt über Instanzen). */
  store?: 'memory' | 'postgres';
}

/** Konfiguration aus der Umgebung; `false`, wenn Rate-Limiting abgeschaltet ist. */
export function rateLimitAusEnv(): RateLimitConfig | false {
  if (!env.RATE_LIMIT_ENABLED) return false;

  return {
    globalWindowSeconds: env.RATE_LIMIT_WINDOW_SECONDS,
    globalMax: env.RATE_LIMIT_MAX,
    authWindowSeconds: env.AUTH_RATE_LIMIT_WINDOW_SECONDS,
    authMax: env.AUTH_RATE_LIMIT_MAX,
    refreshWindowSeconds: env.REFRESH_RATE_LIMIT_WINDOW_SECONDS,
    refreshMax: env.REFRESH_RATE_LIMIT_MAX,
    store: env.RATE_LIMIT_STORE,
  };
}

function antworte429(res: Response, text: string): void {
  res.status(429).json({ error: text });
}

/** Grober Schutz gegen Lastspitzen – gilt für alle API-Routen. */
export function erstelleGlobalenLimiter(
  cfg: RateLimitConfig,
  store?: Store,
): RateLimitRequestHandler {
  return rateLimit({
    windowMs: cfg.globalWindowSeconds * 1000,
    limit: cfg.globalMax,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    ...(store ? { store } : {}),
    handler: (_req, res) => {
      antworte429(res, 'Zu viele Anfragen. Bitte versuche es später erneut.');
    },
  });
}

function emailAusAnfrage(req: Request): string {
  const koerper = req.body as { email?: unknown } | undefined;

  return typeof koerper?.email === 'string'
    ? koerper.email.trim().toLowerCase()
    : '';
}

/**
 * Limiter für den Login. Begrenzt pro IP **und** E-Mail, damit ein
 * ausgesperrtes Konto nicht alle Nutzer hinter derselben (NAT-)IP blockiert.
 * Erfolgreiche Anmeldungen zählen nicht mit.
 */
export function erstelleAuthLimiter(
  cfg: RateLimitConfig,
  store?: Store,
): RateLimitRequestHandler {
  return rateLimit({
    windowMs: cfg.authWindowSeconds * 1000,
    limit: cfg.authMax,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    skipSuccessfulRequests: true,
    ...(store ? { store } : {}),
    keyGenerator: (req) =>
      `${ipKeyGenerator(req.ip ?? '')}:${emailAusAnfrage(req)}`,
    handler: (_req, res) => {
      antworte429(
        res,
        'Zu viele Anmeldeversuche. Bitte versuche es später erneut.',
      );
    },
  });
}

/**
 * Limiter für Refresh-Aufrufe (pro IP). Erfolgreiche Rotationen zählen nicht,
 * nur ungültige/wiederholte Einlösungen.
 */
export function erstelleRefreshLimiter(
  cfg: RateLimitConfig,
  store?: Store,
): RateLimitRequestHandler {
  return rateLimit({
    windowMs: cfg.refreshWindowSeconds * 1000,
    limit: cfg.refreshMax,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    skipSuccessfulRequests: true,
    ...(store ? { store } : {}),
    handler: (_req, res) => {
      antworte429(res, 'Zu viele Token-Erneuerungen. Bitte später erneut.');
    },
  });
}
