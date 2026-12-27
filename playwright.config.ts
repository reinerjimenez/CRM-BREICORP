import { defineConfig } from '@playwright/test';
import { existsSync } from 'node:fs';
if (existsSync('.env.test.local')) process.loadEnvFile('.env.test.local');

export default defineConfig({
  testDir: './tests/e2e',
  timeout: 30000,
  use: {
    baseURL: 'http://127.0.0.1:3027',
    trace: 'retain-on-failure',
    launchOptions: process.platform === 'win32'
      ? { executablePath: 'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe' }
      : {},
  },
  webServer: {
    command: 'node node_modules/next/dist/bin/next start --hostname 127.0.0.1 --port 3027',
    url: 'http://127.0.0.1:3027/api/health',
    reuseExistingServer: !process.env.CI,
    timeout: 120000,
  },
});
