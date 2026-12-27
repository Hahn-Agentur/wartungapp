import 'dotenv/config';
import { z } from 'zod';

const DEV_SECRET = 'dev-only-secret-change-me-123';

const boolAusEnv = z
  .enum(['true', 'false'])
  .optional()
  .transform((wert) => wert === 'true');

const envSchema = z.object({
  NODE_ENV: z
    .enum(['development', 'test', 'production'])
    .default('development'),
  PORT: z.coerce.number().int().positive().default(3000),
  // Log-Ausführlichkeit; 'silent' unterdrückt alle Ausgaben.
  LOG_LEVEL: z
    .enum(['debug', 'info', 'warn', 'error', 'silent'])
    .default('info'),
  DATABASE_URL: z
    .string()
    .min(1)
    .default('postgres://wartung:wartung@localhost:5432/wartung'),
  DATABASE_SSL: boolAusEnv,
  DB_POOL_MAX: z.coerce.number().int().positive().max(50).default(5),
  // Timeouts (Millisekunden): Verbindungsaufbau, ungenutzte Verbindungen,
  // Statement-Laufzeit und Leerlauf in einer Transaktion.
  DB_CONNECT_TIMEOUT_MS: z.coerce.number().int().positive().default(10_000),
  DB_IDLE_TIMEOUT_MS: z.coerce.number().int().positive().default(30_000),
  DB_STATEMENT_TIMEOUT_MS: z.coerce.number().int().positive().default(15_000),
  DB_IDLE_TX_TIMEOUT_MS: z.coerce.number().int().positive().default(15_000),
  JWT_SECRET: z.string().min(16).default(DEV_SECRET),
  // Kurze Lebensdauer; die App erneuert abgelaufene Access-Tokens automatisch
  // über den Refresh-Token (siehe `lib/services/api_client.dart`).
  JWT_ACCESS_SECONDS: z.coerce.number().int().positive().default(30 * 60),
  REFRESH_TOKEN_DAYS: z.coerce.number().int().positive().default(30),
  UPLOAD_DIR: z.string().min(1).default('./uploads'),
  // Kommagetrennte Liste erlaubter CORS-Origins (Web-Clients). Leer/ungesetzt
  // bedeutet: keine CORS-Header (die native App und Firebase-Proxy brauchen
  // kein CORS).
  CORS_ORIGINS: z.string().optional(),
  // Rate-Limiting (Schutz vor Brute-Force/Lastspitzen).
  RATE_LIMIT_ENABLED: z
    .enum(['true', 'false'])
    .optional()
    .transform((wert) => wert !== 'false'),
  RATE_LIMIT_WINDOW_SECONDS: z.coerce.number().int().positive().default(60),
  RATE_LIMIT_MAX: z.coerce.number().int().positive().default(300),
  // Speicher für das Rate-Limiting: 'memory' (pro Instanz) oder 'postgres'
  // (geteilt über alle Instanzen – in Produktion empfohlen).
  RATE_LIMIT_STORE: z.enum(['memory', 'postgres']).default('memory'),
  AUTH_RATE_LIMIT_WINDOW_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(900),
  AUTH_RATE_LIMIT_MAX: z.coerce.number().int().positive().default(10),
  REFRESH_RATE_LIMIT_WINDOW_SECONDS: z.coerce
    .number()
    .int()
    .positive()
    .default(60),
  REFRESH_RATE_LIMIT_MAX: z.coerce.number().int().positive().default(60),
  // Optionaler Objektspeicher (Supabase Storage). Ohne Angabe: lokales Verzeichnis.
  SUPABASE_URL: z.string().url().optional(),
  SUPABASE_SERVICE_ROLE_KEY: z.string().min(1).optional(),
  SUPABASE_STORAGE_BUCKET: z.string().min(1).default('fotos'),
});

export type Env = z.infer<typeof envSchema>;

export function loadEnv(source: NodeJS.ProcessEnv = process.env): Env {
  const env = envSchema.parse(source);

  if (env.NODE_ENV === 'production' && env.JWT_SECRET === DEV_SECRET) {
    throw new Error(
      'JWT_SECRET muss in Produktion über die Umgebung gesetzt werden.',
    );
  }

  return env;
}

export const env = loadEnv();

/** Zerlegt die kommagetrennte `CORS_ORIGINS`-Liste in einzelne Origins. */
export function parseCorsOrigins(wert: string | undefined): string[] {
  return (wert ?? '')
    .split(',')
    .map((eintrag) => eintrag.trim())
    .filter((eintrag) => eintrag.length > 0);
}

/** Erlaubte CORS-Origins aus der Umgebung (leer = kein CORS). */
export function corsOriginsAusEnv(): string[] {
  return parseCorsOrigins(env.CORS_ORIGINS);
}
