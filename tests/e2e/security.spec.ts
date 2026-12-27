import { expect, test } from '@playwright/test';

test('healthcheck is public and stable', async ({ page }) => {
  const response = await page.goto('/api/health', { waitUntil: 'domcontentloaded' });
  expect(response?.status()).toBe(200);
  await expect(page.locator('body')).toContainText('{"status":"ok"}');
});

test('the internal access form renders', async ({ page }) => {
  await page.goto('/acceso', { waitUntil: 'domcontentloaded' });
  await expect(page.getByRole('heading', { name: 'Tu espacio de trabajo' })).toBeVisible();
  await expect(page.getByLabel('Correo electrónico')).toBeVisible();
});

test('commercial and treasury screens require an authenticated user', async ({ page }) => {
  await page.goto('/comercial', { waitUntil: 'domcontentloaded' });
  await expect(page).toHaveURL(/\/acceso$/);
  await page.goto('/finanzas/controles', { waitUntil: 'domcontentloaded' });
  await expect(page).toHaveURL(/\/acceso$/);
  await page.goto('/seguridad/mfa', { waitUntil: 'domcontentloaded' });
  await expect(page).toHaveURL(/\/acceso$/);
});

test('the ledger and its setup require an authenticated user', async ({ page }) => {
  for (const path of ['/contabilidad', '/contabilidad/configuracion']) {
    await page.goto(path, { waitUntil: 'domcontentloaded' });
    await expect(page).toHaveURL(/\/acceso$/);
  }
});
