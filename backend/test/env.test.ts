import { describe, expect, it } from 'vitest';

import { loadEnv } from '../src/config/env.js';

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

  it('akzeptiert ein eigenes Secret in Produktion', () => {
    const env = loadEnv({
      NODE_ENV: 'production',
      JWT_SECRET: 'ein-ausreichend-langes-produktions-secret',
    });

    expect(env.NODE_ENV).toBe('production');
  });
});
