import type { Page } from '@playwright/test';
import { test, expect, asRole } from '../fixtures/test.js';
import {
  ACTIVE_PROGRAM_ERROR,
  api,
  countyLabel,
  programByName,
  type ProgramRow,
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

type StoredCounty = { _id?: string; name?: string };
const countyIds = (p: { counties: unknown[] }) => (p.counties as StoredCounty[]).map((c) => c._id ?? String(c)).sort();

/** Opens Alabama and unchecks every stored county but the last one (each save must be a 200), returning that last one. */
async function reduceToLastCounty(page: Page, programId: string, names: string[]): Promise<string> {
  await page.getByRole('button', { name: /^Alabama/ }).click();
  for (const name of names.slice(0, -1)) {
    const saved = page.waitForResponse(
      (r) => r.request().method() === 'PATCH' && r.url().includes(`/api/subscriptions/${programId}`),
    );
    await countyLabel(page, name).click();
    expect((await saved).status()).toBe(200);
  }
  return names[names.length - 1];
}

/** Puts the shared program back on exactly the counties it had, through the app API, and proves it. */
async function restoreProgram(page: Page, start: ProgramRow): Promise<void> {
  const res = await api(page, 'patch', `/subscriptions/${start._id}`, {
    states: start.states,
    counties: (start.counties as StoredCounty[]).map((c) => c._id ?? c),
  });
  expect(res.ok()).toBe(true);
  const back = await programByName(page, start.name);
  expect(back.states).toEqual(start.states);
  expect(countyIds(back)).toEqual(countyIds(start));
}

test.describe('Active program never autosaves an empty target area', () => {
  test('Browser — last county unchecked on an active program', async ({ page }) => {
    const program = await programByName(page, 'AutoMatch #6');
    expect(program.active).toBe(true);
    const names = (program.counties as StoredCounty[]).map((c) => c.name ?? '');
    expect(names.length).toBeGreaterThan(0);
    const writes = watchWrites(page, program._id);
    await page.goto(targetAreaUrl(program._id));
    try {
      const last = await reduceToLastCounty(page, program._id, names);
      const before = writes.length;
      await countyLabel(page, last).click();

      await expect(page.getByTestId('automatch-step-error')).toHaveText(ACTIVE_PROGRAM_ERROR);
      expect(writes).toHaveLength(before);
      const stored = await programByName(page, 'AutoMatch #6');
      expect(stored.states).toEqual(['AL']);
      expect(stored.counties).toHaveLength(1);

      // The refusal puts the picker back on the stored selection: the last county is checked again.
      await expect(countyLabel(page, last).getByRole('checkbox')).toBeChecked();
      expect(writes).toHaveLength(before);
    } finally {
      await restoreProgram(page, program);
    }
  });

  test('Refused change puts the picker back to the stored selection', async ({ page }) => {
    const program = await programByName(page, 'AutoMatch #6');
    const names = (program.counties as StoredCounty[]).map((c) => c.name ?? '');
    expect(names.length).toBeGreaterThan(0);
    const writes = watchWrites(page, program._id);
    await page.goto(targetAreaUrl(program._id));
    try {
      const last = await reduceToLastCounty(page, program._id, names);
      const before = writes.length;
      await countyLabel(page, last).click();
      await expect(page.getByTestId('automatch-step-error')).toHaveText(ACTIVE_PROGRAM_ERROR);
      await expect(countyLabel(page, last).getByRole('checkbox')).toBeChecked();
      expect(writes).toHaveLength(before);

      // A later change in another state is saved on top of the stored selection, not the refused one.
      const save = page.waitForRequest((r) => r.method() === 'PATCH' && r.url().includes(`/api/subscriptions/${program._id}`));
      await page.getByRole('button', { name: /^Arizona/ }).click();
      await page.locator('app-auto-match-subscription-checkbox label').nth(1).click();
      const body = (await save).postDataJSON();
      expect(body.states).toEqual(expect.arrayContaining(['AL', 'AZ']));
      expect(body.counties).toHaveLength(2);
    } finally {
      await restoreProgram(page, program);
    }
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

test.describe('Target Area step has no saved-filters block', () => {
  test('Wizard renders the Target Area step without saved filters', async ({ page }) => {
    // The account must own a saved LeadFeed filter, otherwise the absence below proves nothing.
    const owned = await api(page, 'get', '/user_filters/user?page=1&limit=100');
    expect(owned.ok()).toBe(true);
    const filters = ((await owned.json()).docs ?? []) as unknown[];
    test.skip(filters.length === 0, 'account owns no saved LeadFeed filter — the negative would be vacuous');

    const program = await programByName(page, 'AutoMatch #6');
    const filterRequests: string[] = [];
    page.on('request', (r) => {
      if (r.url().includes('/api/user_filters/user')) filterRequests.push(r.url());
    });
    await page.goto(targetAreaUrl(program._id));

    // Positive control: the step is fully rendered (heading + loaded state picker).
    await expect(page.getByText('Set your target area')).toBeVisible();
    await expect(page.getByRole('button', { name: /^Alabama/ })).toBeVisible();

    await expect(page.getByText('Saved LeadFeed filters')).toHaveCount(0);
    await expect(page.getByTestId('automatch-saved-filters')).toHaveCount(0);
    expect(filterRequests).toEqual([]);
  });
});
