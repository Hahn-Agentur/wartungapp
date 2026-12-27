import { env } from '../config/env.js';

/**
 * Minimaler, abhängigkeitsfreier strukturierter Logger.
 *
 * Jede Zeile ist ein JSON-Objekt mit den Cloud-Logging-Standardfeldern
 * `severity` und `message` (plus `zeit` und beliebigen Feldern). Dadurch
 * ordnet Cloud Logging den Schweregrad automatisch zu und lässt sich nach
 * Feldern filtern. `warn`/`error` gehen nach stderr, alles andere nach stdout.
 */

export type LogLevel = 'debug' | 'info' | 'warn' | 'error' | 'silent';

const STUFEN: Record<LogLevel, number> = {
  debug: 10,
  info: 20,
  warn: 30,
  error: 40,
  silent: 100,
};

/** Auf Cloud-Logging abgestimmte Schweregrade. */
const SEVERITY: Record<Exclude<LogLevel, 'silent'>, string> = {
  debug: 'DEBUG',
  info: 'INFO',
  warn: 'WARNING',
  error: 'ERROR',
};

export interface LogFelder {
  [schluessel: string]: unknown;
}

/** Schreibt eine Log-Zeile, sofern das Level die Schwelle erreicht. */
export function protokolliere(
  level: Exclude<LogLevel, 'silent'>,
  nachricht: string,
  felder: LogFelder = {},
): void {
  if (STUFEN[level] < STUFEN[env.LOG_LEVEL]) return;

  const zeile = JSON.stringify({
    severity: SEVERITY[level],
    message: nachricht,
    zeit: new Date().toISOString(),
    ...felder,
  });

  const strom =
    level === 'error' || level === 'warn' ? process.stderr : process.stdout;

  strom.write(`${zeile}\n`);
}

export const logger = {
  debug: (nachricht: string, felder?: LogFelder) =>
    protokolliere('debug', nachricht, felder),
  info: (nachricht: string, felder?: LogFelder) =>
    protokolliere('info', nachricht, felder),
  warn: (nachricht: string, felder?: LogFelder) =>
    protokolliere('warn', nachricht, felder),
  error: (nachricht: string, felder?: LogFelder) =>
    protokolliere('error', nachricht, felder),
};
