import { test, expect, asRole } from '../fixtures/test.js';
import {
  ACTIVE_PROGRAM_ERROR,
  api,
  countyLabel,
  listPrograms,
  programByName,
  targetAreaUrl,
  watchWrites,
} from './automatch-setup-wizard.helpers.js';

test.use(asRole('wholesaler'));

test.beforeEach(async ({ page, allowRuntimeFailure }) => {
  allowRuntimeFailure(/\/api\/v2\/cart\/summary/, 'pre-existing 502 from the monorepo gateway — unrelated to AutoMatch');
  allowRuntimeFailure(/hs-scripts\.com|favicon-test|clarity|googletag|doubleclick|stripe/, 'third-party / dev-only assets unrelated to AutoMatch');
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto('/auto-match');
});

test.describe('Active program never autosaves an empty target area', () => {
  test('Browser — last county unchecked on an active program', async ({ page }) => {
    const program = await programByName(page, 'AutoMatch #6');
    expect(program.active).toBe(true);
    const writes = watchWrites(page, program._id);
    await page.goto(targetAreaUrl(program._id));

    await page.getByRole('button', { name: /^Alabama/ }).click();
    await countyLabel(page, 'Autauga').click();

    await expect(page.getByTestId('automatch-step-error')).toHaveText(ACTIVE_PROGRAM_ERROR);
    expect(writes).toHaveLength(0);
    const stored = await programByName(page, 'AutoMatch #6');
    expect(stored.states).toEqual(['AL']);
    expect(stored.counties).toHaveLength(1);

    // The refusal puts the picker back on the stored selection: Autauga is checked again.
    await expect(countyLabel(page, 'Autauga').getByRole('checkbox')).toBeChecked();
    expect(writes).toHaveLength(0);
  });

  test('Refused change puts the picker back to the stored selection', async ({ page }) => {
    const program = await programByName(page, 'AutoMatch #6');
    const writes = watchWrites(page, program._id);
    await page.goto(targetAreaUrl(program._id));
    try {
      await page.getByRole('button', { name: /^Alabama/ }).click();
      await countyLabel(page, 'Autauga').click();
      await expect(page.getByTestId('automatch-step-error')).toHaveText(ACTIVE_PROGRAM_ERROR);
      await expect(countyLabel(page, 'Autauga').getByRole('checkbox')).toBeChecked();
      expect(writes).toHaveLength(0);

      // A later change in another state is saved on top of the stored selection, not the refused one.
      const save = page.waitForRequest((r) => r.method() === 'PATCH' && r.url().includes(`/api/subscriptions/${program._id}`));
      await page.getByRole('button', { name: /^Arizona/ }).click();
      await page.locator('app-auto-match-subscription-checkbox label').nth(1).click();
      const body = (await save).postDataJSON();
      expect(body.states).toEqual(expect.arrayContaining(['AL', 'AZ']));
      expect(body.counties).toHaveLength(2);
    } finally {
      // Put the shared program back: AL + its one county.
      await api(page, 'patch', `/subscriptions/${program._id}`, {
        states: program.states,
        counties: (program.counties as { _id?: string }[]).map((c) => c._id ?? c),
      });
    }
    const stored = await programByName(page, 'AutoMatch #6');
    expect(stored.states).toEqual(['AL']);
    expect(stored.counties).toHaveLength(1);
  });

  test('Browser — draft keeps today\'s autosave', async ({ page }) => {
    const draft = await programByName(page, 'AutoMatch #3');
    expect(draft.active).toBe(false);
    const writes = watchWrites(page, draft._id);
    await page.goto(targetAreaUrl(draft._id));
    try {
      await page.getByRole('button', { name: /^Arizona/ }).click();
      const emptied = page.waitForRequest((r) => r.method() === 'PATCH' && r.url().includes(`/api/subscriptions/${draft._id}`));
      await page.getByRole('button', { name: 'Unselect all' }).click();
      expect((await emptied).postDataJSON()).toMatchObject({ states: [] });
      await expect(page.getByTestId('automatch-step-error')).toHaveCount(0);
    } finally {
      // Put the shared draft back: AZ with all its counties.
      await page.getByRole('button', { name: 'Arizona' }).click();
      await page.getByRole('button', { name: 'Select all' }).click();
      await expect.poll(async () => (await programByName(page, 'AutoMatch #3')).counties.length).toBe(draft.counties.length);
    }
    expect(writes.length).toBeGreaterThan(0);
  });
});

test.describe('Saved filter with states applies its states', () => {
  test('Browser — saved filter with states applies to a draft', async ({ page }) => {
    // A wholesaler cannot delete a program (DELETE /subscriptions/:id is 403), so drafts this test
    // created before are reused instead of piling up toward the 10-program limit.
    const reusable = (await listPrograms(page)).find(
      (p) => !p.active && p.counties.length === 0 && p.zips.length === 0 && p.states.every((s) => s === 'GA'),
    );
    let id = reusable?._id;
    if (!id) {
      await page.getByRole('button', { name: 'Create New AutoMatch' }).click();
      await page.waitForURL(/\/auto-match\/[0-9a-f]{24}/);
      id = page.url().match(/\/auto-match\/([0-9a-f]{24})/)![1];
    }
    expect((await api(page, 'patch', `/subscriptions/${id}`, { states: [], counties: [] })).ok()).toBe(true);

    await page.goto(targetAreaUrl(id));
    const applied = page.waitForRequest((r) => r.method() === 'PATCH' && r.url().includes(`/api/subscriptions/${id}`));
    await page.getByTestId('automatch-saved-filter').filter({ hasText: 'ilya-7573-tmp' }).click();
    const body = (await applied).postDataJSON();
    expect(body.states).toEqual(['GA']);
    expect(body.counties).toEqual([]);
    await expect(page.getByRole('button', { name: /^Georgia/ })).toBeVisible();
    await expect(page.getByTestId('automatch-step-error')).toHaveCount(0);
  });

  test('Browser — saved filter without geo is refused on an active program', async ({ page }) => {
    const program = await programByName(page, 'AutoMatch #6');
    const created = await api(page, 'post', '/user_filters', { name: 'ilya-7793-nogeo', query: { status: 'new' } });
    expect(created.ok()).toBe(true);
    const filterId = (await created.json())._id as string;
    try {
      const writes = watchWrites(page, program._id);
      await page.goto(targetAreaUrl(program._id));
      await page.getByTestId('automatch-saved-filter').filter({ hasText: 'ilya-7793-nogeo' }).click();

      await expect(page.getByTestId('automatch-step-error')).toHaveText(ACTIVE_PROGRAM_ERROR);
      expect(writes).toHaveLength(0);
      await expect(page.getByRole('button', { name: /^Alabama\s*1 selected/ })).toBeVisible();
    } finally {
      await api(page, 'delete', `/user_filters/${filterId}`);
    }
  });
});
