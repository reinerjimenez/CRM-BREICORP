import { randomUUID } from 'node:crypto';
import { createClient } from '@supabase/supabase-js';
import { expect, test } from '@playwright/test';

test('a signed-in account cannot fetch another account private document', async ({ page }) => {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.SUPABASE_SECRET_KEY;
  expect(url, 'local Supabase URL must be provided by npm run db:env').toBeTruthy();
  expect(key, 'local service key must be provided by npm run db:env').toBeTruthy();
  expect(['127.0.0.1', 'localhost']).toContain(new URL(url!).hostname);
  const admin = createClient(url!, key!, { auth: { persistSession: false, autoRefreshToken: false } });
  const password = `E7-local-${randomUUID()}-aA1!`;
  let firstUserId: string | undefined;
  let secondUserId: string | undefined;
  let documentId: string | undefined;
  try {
    const first = await admin.auth.admin.createUser({
      email: `e7-account-a-${randomUUID()}@example.test`, password, email_confirm: true,
      user_metadata: { display_name: 'E7 fixture A' },
    });
    expect(first.error).toBeNull();
    expect(first.data.user).toBeTruthy();
    firstUserId = first.data.user!.id;

    const second = await admin.auth.admin.createUser({
      email: `e7-account-b-${randomUUID()}@example.test`, password: `E7-local-${randomUUID()}-bB2!`, email_confirm: true,
      user_metadata: { display_name: 'E7 fixture B' },
    });
    expect(second.error).toBeNull();
    expect(second.data.user).toBeTruthy();
    secondUserId = second.data.user!.id;

    documentId = randomUUID();
    const inserted = await admin.from('documents').insert({
      id: documentId,
      bucket_id: 'private-documents',
      object_path: `${secondUserId}/e7-isolation-${documentId}.bin`,
      owner_id: secondUserId,
      resource_type: 'e7_isolation_fixture',
      resource_id: randomUUID(),
    });
    expect(inserted.error).toBeNull();

    await page.goto('/acceso', { waitUntil: 'domcontentloaded' });
    await page.locator('#email').fill(first.data.user!.email!);
    await page.locator('#password').fill(password);
    await page.getByRole('button', { name: 'Ingresar al CRM' }).click();
    await expect(page).toHaveURL(/\/inicio$/);

    const response = await page.request.get(`/api/documents/${documentId}`);
    expect(response.status()).toBe(404);
  } finally {
    if (documentId) {
      const removed = await admin.from('documents').delete().eq('id', documentId);
      expect(removed.error).toBeNull();
    }
    if (firstUserId) {
      const removed = await admin.auth.admin.deleteUser(firstUserId);
      expect(removed.error).toBeNull();
    }
    if (secondUserId) {
      const removed = await admin.auth.admin.deleteUser(secondUserId);
      expect(removed.error).toBeNull();
    }
  }
});
