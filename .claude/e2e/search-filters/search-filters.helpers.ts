import { expect } from '../fixtures/test.js';
import type { Page, Route } from '@playwright/test';

/**
 * Shared by every spec file of the search-filters capability — the promoted `search-filters.spec.ts`
 * and each ticket's `<KEY>.pending.spec.ts` alike, so a test keeps working unchanged when
 * /dev-spec-sync promotes it. Not a spec file itself (no `.spec.ts`), so the runner never collects it.
 */

/**
 * Hosted on /my-leads, not /leads, on purpose. Both pages mount the same More Filters modal over the
 * same store and each runs its own count probe, so either proves the contract — but /leads' probe
 * (`/leads/all`) goes through the legacy BE's `search-service` on :3002, which the local workspace
 * does not run. A spec anchored there would be permanently red against a dependency this repo cannot
 * start, and a suite that cries wolf gets ignored. /my-leads probes `/orders/all`, which the local
 * backend answers. Verified 2026-08-31 (ISTL-7542): the full old -> loader -> new cycle reproduces here.
 */
export const HOST_ROUTE = '/my-leads';

/**
 * Hosted on /leads on purpose: the Save-filter button only renders for the `leads` entity config
 * (`saveButton: true`) — MyCRM's `/my-leads` (orders entity) has `saveButton: false` and never mounts it.
 */
export const LEADS_ROUTE = '/leads';

/** The count-only probe the modal footer fires: the list endpoint with limit=1. */
export const PROBE = /\/orders\/all\?.*\blimit=1\b/;

/** "Show results" with no number at all — the countless state. */
export const COUNTLESS = /^\s*Show results\s*$/;

/** Third-party analytics/assets the page pulls in. Not this app, and Chrome's ORB blocks them anyway. */
export const THIRD_PARTY = /(hs-scripts\.com|speed-to-lead-test\.s3\.amazonaws\.com)/;

/** The leads-list request the search box drives on /leads. */
export const LEADS_LIST = /\/leads\/all(\?|$)/;

export const compactBar = (page: Page) => page.locator('.search-filters__compact');

export async function boxOf(locator: ReturnType<Page['locator']>) {
  const box = await locator.boundingBox();
  expect(box).toBeTruthy();
  return box!;
}

export async function openMoreFilters(page: Page): Promise<void> {
  // Two identical triggers exist (desktop grid + mobile grid); exactly one is ever visible.
  // Label renamed More Filters → All filters by ISTL-7564 (release 18.12.0).
  await page
    .getByRole('button', { name: 'All filters' })
    .filter({ visible: true })
    .first()
    .click();

  await expect(page.getByTestId('filters-more-apply')).toBeVisible();
}

/**
 * Any two DIFFERENT chips in the open modal. Which ones does not matter — the contract is about
 * the draft CHANGING, not about a particular filter — so this deliberately does not name a value
 * that a lead_params enum change could rename out from under the test.
 */
export async function clickChip(page: Page, index: number): Promise<void> {
  const chip = page.locator('[data-testid^="chip-checkbox-"]').nth(index);
  await expect(chip).toBeAttached();
  // The <input> is visually replaced by its pill label, so click the label the user actually hits.
  await chip.locator('xpath=ancestor::label[1]').click();
}

/**
 * Intercept the next count probe and keep it unanswered until the returned function is called.
 * Returns a release that lets the real request through and removes the interception.
 */
export async function holdNextProbe(page: Page): Promise<() => Promise<void>> {
  let releaseHeld: (() => void) | undefined;
  const held = new Promise<void>((resolve) => {
    releaseHeld = resolve;
  });

  await page.route(PROBE, async (route: Route) => {
    await held;
    await route.continue();
  });

  return async () => {
    releaseHeld?.();
    await page.unroute(PROBE);
  };
}

/**
 * The two excuses every /leads load needs: a pre-existing, unrelated monorepo-gateway 502, and the
 * third-party scripts a test abandons ('aborted', not 'failed', so the runtime guard reads them as
 * the test's doing rather than the app's).
 */
export async function excusePreExisting(
  page: Page,
  allowRuntimeFailure: (pattern: RegExp, reason: string) => void,
): Promise<void> {
  allowRuntimeFailure(
    /\/api\/v2\/cart\/summary/,
    'pre-existing 502 from the monorepo gateway — unrelated to search-filters',
  );
  await page.route(THIRD_PARTY, (route) => route.abort('aborted'));
}

/**
 * Open /leads and return the visible search box once the page has settled: the first leads-list
 * response has landed, so the banners that mount above the search box (both gated on the user's
 * options) are in place and the layout no longer shifts under a pointer. The response wait is armed
 * BEFORE the navigation — that first response can land before `load`, and a wait armed afterwards
 * would then hang on a response that already went by. By type, not role — the input is a combobox
 * (aria-autocomplete) on dev and a plain searchbox on main; `type="search"` is the one stable handle.
 */
export async function openLeadsSettled(page: Page) {
  const firstList = page.waitForResponse((response) => LEADS_LIST.test(response.url()));
  await page.goto(LEADS_ROUTE);
  await firstList;
  const searchBox = page.locator('input[type="search"]').filter({ visible: true }).first();
  await expect(searchBox).toBeVisible();
  return searchBox;
}

/**
 * Expose the Year built section regardless of the backend: flips `filter` on the `year` lead param in
 * GET /api/settings/enums. A no-op once the backend sets `filter: true` on `year` (ISTL-7787 BE ask).
 */
export async function exposeYearBuiltFilter(page: Page): Promise<void> {
  await page.route('**/api/settings/enums*', async (route: Route) => {
    const response = await route.fetch();
    const json = await response.json();
    for (const param of json?.lead_params ?? []) {
      if (param.field === 'year') param.filter = true;
    }
    await route.fulfill({ response, json });
  });
}
