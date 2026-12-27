import { expect, test } from '@playwright/test';

test('reports page and API reject anonymous access', async ({ page, request }) => {
  await page.goto('/reportes', { waitUntil: 'domcontentloaded' });
  await expect(page).toHaveURL(/\/acceso$/);
  const response = await request.get('/api/reports/resumen?from=2026-12-01&to=2026-12-26');
  expect(response.status()).toBe(401);
  await expect(response.json()).resolves.toMatchObject({ error: { code: 'UNAUTHENTICATED' } });
});
