import { expect, test } from '@playwright/test';

test('Capital portal rejects anonymous access', async ({ page }) => {
  await page.goto('/portal/capital/oportunidades', { waitUntil: 'domcontentloaded' });
  await expect(page).toHaveURL(/\/acceso$/);
  await expect(page.getByRole('heading', { name: 'Tu espacio de trabajo' })).toBeVisible();
});

test('advisor screens remain behind authentication', async ({ page }) => {
  for (const path of ['/capital/expedientes', '/capital/creditos', '/capital/identidades', '/capital/comisiones', '/capital/oportunidades']) {
    await page.goto(path, { waitUntil: 'domcontentloaded' });
    await expect(page).toHaveURL(/\/acceso$/);
  }
});
