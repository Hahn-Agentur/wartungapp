import type { NextFunction, Request, RequestHandler, Response } from 'express';
import { ZodError, type ZodType } from 'zod';

export class HttpError extends Error {
  constructor(
    public readonly status: number,
    message: string,
    public readonly details?: unknown,
  ) {
    super(message);
    this.name = 'HttpError';
  }
}

type AsyncHandler = (
  req: Request,
  res: Response,
  next: NextFunction,
) => Promise<unknown>;

export function asyncHandler(fn: AsyncHandler): RequestHandler {
  return (req, res, next) => {
    fn(req, res, next).catch(next);
  };
}

export function validiere<T>(schema: ZodType<T>, daten: unknown): T {
  try {
    return schema.parse(daten);
  } catch (fehler) {
    if (fehler instanceof ZodError) {
      throw new HttpError(400, 'Ungültige Eingabedaten', fehler.issues);
    }
    throw fehler;
  }
}

export function istDatenbankFehler(
  fehler: unknown,
  code: string,
): boolean {
  return (
    typeof fehler === 'object' &&
    fehler !== null &&
    'code' in fehler &&
    fehler.code === code
  );
}
