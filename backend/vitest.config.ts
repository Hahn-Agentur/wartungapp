import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    environment: 'node',
    include: ['test/**/*.test.ts'],
    env: {
      // Request-Logging in Tests still halten.
      LOG_LEVEL: 'silent',
    },
  },
});
