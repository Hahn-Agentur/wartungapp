import { randomUUID } from 'node:crypto';

import type { RequestHandler } from 'express';

import { logger } from './logger.js';

const MAX_ID_LAENGE = 128;

/**
 * Vergibt (oder übernimmt) eine Request-ID, gibt sie im Antwort-Header
 * `x-request-id` zurück und protokolliert jede Anfrage mit Status und Dauer.
 *
 * Dadurch lassen sich Fehler in den Logs eindeutig einer Anfrage zuordnen.
 */
export const requestProtokoll: RequestHandler = (req, res, next) => {
  const uebergeben = req.header('x-request-id');
  const requestId =
    uebergeben && uebergeben.length > 0 && uebergeben.length <= MAX_ID_LAENGE
      ? uebergeben
      : randomUUID();

  res.locals.requestId = requestId;
  res.setHeader('x-request-id', requestId);

  const start = process.hrtime.bigint();

  res.on('finish', () => {
    const dauerMs =
      Math.round(Number(process.hrtime.bigint() - start) / 1e5) / 10;
    const felder = {
      requestId,
      methode: req.method,
      pfad: req.originalUrl,
      status: res.statusCode,
      dauerMs,
      ip: req.ip,
    };

    if (res.statusCode >= 500) {
      logger.error('Anfrage fehlgeschlagen', felder);
    } else if (res.statusCode >= 400) {
      logger.warn('Anfrage abgelehnt', felder);
    } else {
      logger.info('Anfrage', felder);
    }
  });

  next();
};
