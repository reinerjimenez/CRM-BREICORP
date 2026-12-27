import { expect, test } from '@playwright/test';

test('critical routes deny anonymous access, including direct API calls', async ({ page, request }) => {
  for (const route of ['/reportes', '/contabilidad', '/capital/oportunidades', '/portal/capital/oportunidades']) {
    await page.goto(route, { waitUntil: 'domcontentloaded' });
    await expect(page).toHaveURL(/\/acceso$/);
  }

  const report = await request.get('/api/reports/resumen?from=2026-12-01&to=2026-12-26');
  expect(report.status()).toBe(401);
  await expect(report.json()).resolves.toMatchObject({ error: { code: 'UNAUTHENTICATED' } });
});

test('access form supports a narrow viewport and exposes labelled controls', async ({ page }) => {
  await page.setViewportSize({ width: 360, height: 740 });
  await page.goto('/acceso', { waitUntil: 'domcontentloaded' });
  await expect(page.getByRole('heading', { name: 'Tu espacio de trabajo' })).toBeVisible();
  await expect(page.getByRole('main')).toBeVisible();
  await page.locator('#email').focus();
  await page.keyboard.press('Tab');
  await expect(page.locator('#password')).toBeFocused();
  await page.keyboard.press('Tab');
  await expect(page.getByRole('button', { name: 'Ingresar al CRM' })).toBeFocused();

  const unlabeledInputs = await page.locator('input:visible').evaluateAll((inputs) => inputs.filter((input) => {
    const element = input as HTMLInputElement;
    return !element.labels?.length && !element.getAttribute('aria-label');
  }).length);
  expect(unlabeledInputs).toBe(0);
  expect(await page.locator('body').evaluate((body) => body.scrollWidth <= window.innerWidth)).toBe(true);
});

test('security headers are present on rendered pages', async ({ request }) => {
  const response = await request.get('/acceso');
  expect(response.headers()['x-content-type-options']).toBe('nosniff');
  expect(response.headers()['x-frame-options']).toBe('DENY');
  expect(response.headers()['referrer-policy']).toBe('strict-origin-when-cross-origin');
});
