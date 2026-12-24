import { defineConfig } from '@playwright/test';
import { existsSync } from 'node:fs';
if (existsSync('.env.test.local')) process.loadEnvFile('.env.test.local');

export default defineConfig({
  testDir: './tests/e2e',
  use: { baseURL: 'http://127.0.0.1:3010', trace: 'retain-on-failure' },
  webServer: { command: 'npm run dev -- --hostname 127.0.0.1 --port 3010', url: 'http://127.0.0.1:3010/api/health', reuseExistingServer: false, timeout: 120000 },
});

