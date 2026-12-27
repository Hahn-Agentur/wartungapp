import { describe, expect, it } from 'vitest';

import { loadEnv, parseCorsOrigins } from '../src/config/env.js';

describe('loadEnv', () => {
  it('nutzt sinnvolle Standardwerte für die Entwicklung', () => {
    const env = loadEnv({});

    expect(env.NODE_ENV).toBe('development');
    expect(env.PORT).toBe(3000);
  });

  it('verhindert das Standard-Secret in Produktion', () => {
    expect(() => loadEnv({ NODE_ENV: 'production' })).toThrow(
      /JWT_SECRET/,
    );
  });

  it('nutzt eine kurze Access-Token-Lebensdauer als Standard', () => {
    const env = loadEnv({});

    expect(env.JWT_ACCESS_SECONDS).toBe(1800);
  });

  it('nutzt info als Standard-Log-Level', () => {
    const env = loadEnv({});
    expect(env.LOG_LEVEL).toBe('info');
  });

  it('setzt sinnvolle DB-Timeouts als Standard', () => {
    const env = loadEnv({});

    expect(env.DB_CONNECT_TIMEOUT_MS).toBe(10_000);
    expect(env.DB_IDLE_TIMEOUT_MS).toBe(30_000);
    expect(env.DB_STATEMENT_TIMEOUT_MS).toBe(15_000);
    expect(env.DB_IDLE_TX_TIMEOUT_MS).toBe(15_000);
  });

  it('aktiviert Rate-Limiting standardmäßig', () => {
    const env = loadEnv({});

    expect(env.RATE_LIMIT_ENABLED).toBe(true);
    expect(env.RATE_LIMIT_MAX).toBe(300);
    expect(env.AUTH_RATE_LIMIT_MAX).toBe(10);
    expect(env.RATE_LIMIT_STORE).toBe('memory');
  });

  it('lässt sich das Rate-Limiting abschalten', () => {
    const env = loadEnv({ RATE_LIMIT_ENABLED: 'false' });

    expect(env.RATE_LIMIT_ENABLED).toBe(false);
  });

  it('akzeptiert ein eigenes Secret in Produktion', () => {
    const env = loadEnv({
      NODE_ENV: 'production',
      JWT_SECRET: 'ein-ausreichend-langes-produktions-secret',
    });

    expect(env.NODE_ENV).toBe('production');
  });
});

describe('parseCorsOrigins', () => {
  it('liefert eine leere Liste ohne Angabe', () => {
    expect(parseCorsOrigins(undefined)).toEqual([]);
    expect(parseCorsOrigins('')).toEqual([]);
  });

  it('zerlegt kommagetrennte Origins und ignoriert Leerraum', () => {
    expect(
      parseCorsOrigins('https://a.example.com, https://b.example.com ,'),
    ).toEqual(['https://a.example.com', 'https://b.example.com']);
  });
});
