import type { ErrorRequestHandler, RequestHandler } from 'express';
import multer from 'multer';
import { ZodError } from 'zod';

import { HttpError } from '../lib/http.js';
import { logger } from './logger.js';

export const notFound: RequestHandler = (req, res) => {
  res.status(404).json({ error: 'Not Found', path: req.path });
};

export const errorHandler: ErrorRequestHandler = (
  fehler,
  req,
  res,
  _next,
) => {
  if (fehler instanceof HttpError) {
    res.status(fehler.status).json({
      error: fehler.message,
      ...(fehler.details === undefined ? {} : { details: fehler.details }),
    });
    return;
  }

  if (fehler instanceof ZodError) {
    res.status(400).json({
      error: 'Ungültige Eingabedaten',
      details: fehler.issues,
    });
    return;
  }

  if (fehler instanceof multer.MulterError) {
    const status = fehler.code === 'LIMIT_FILE_SIZE' ? 413 : 400;
    res.status(status).json({ error: `Upload abgelehnt: ${fehler.message}` });
    return;
  }

  logger.error('Unbehandelter Fehler', {
    requestId: res.locals.requestId,
    methode: req.method,
    pfad: req.originalUrl,
    status: 500,
    fehler: fehler instanceof Error ? fehler.message : String(fehler),
    ...(fehler instanceof Error && fehler.stack ? { stack: fehler.stack } : {}),
  });
  res.status(500).json({ error: 'Internal Server Error' });
};
