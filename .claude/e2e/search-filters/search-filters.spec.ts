import { test, expect, asRole } from '../fixtures/test.js';
import type { Page, Route } from '@playwright/test';

/**
 * Capability: search-filters  ->  .claude/specs/search-filters/spec.md
 *
 * Every `test()` title is a Requirement or Scenario name from that living spec, verbatim.
 * That is the link between prose truth and executable truth: rename one, `/dev-e2e heal`
 * notices the other.
 *
 * Data discipline: the local BE reads the SHARED stl-dev database, so nothing here asserts a
 * row count or a specific lead. The contract under test is STRUCTURAL — "the label carries no
 * digits while no answer belongs to the current draft" — which holds for any dataset.
 */

test.use(asRole('wholesaler'));

/**
 * Hosted on /my-leads, not /leads, on purpose. Both pages mount the same More Filters modal over the
 * same store and each runs its own count probe, so either proves the contract — but /leads' probe
 * (`/leads/all`) goes through the legacy BE's `search-service` on :3002, which the local workspace
 * does not run. A spec anchored there would be permanently red against a dependency this repo cannot
 * start, and a suite that cries wolf gets ignored. /my-leads probes `/orders/all`, which the local
 * backend answers. Verified 2026-08-31 (ISTL-7542): the full old -> loader -> new cycle reproduces here.
 */
const HOST_ROUTE = '/my-leads';

/** The count-only probe the modal footer fires: the list endpoint with limit=1. */
const PROBE = /\/orders\/all\?.*\blimit=1\b/;

/** "Show results" with no number at all — the countless state. */
const COUNTLESS = /^\s*Show results\s*$/;

/** Third-party analytics/assets the page pulls in. Not this app, and Chrome's ORB blocks them anyway. */
const THIRD_PARTY = /(hs-scripts\.com|speed-to-lead-test\.s3\.amazonaws\.com)/;

test.describe('Requirement: Show results button with live count', () => {
  test('Scenario: A draft change hides the previous count immediately', async ({
    page,
    allowRuntimeFailure,
  }) => {
    // This route pulls one unrelated pre-existing fault: a 502 from the monorepo gateway on
    // /api/v2/cart/summary, present on every load regardless of the filters modal. Excuse exactly
    // that URL — the guard stays armed for everything else, so a fault this capability's own code
    // introduces still fails the test.
    allowRuntimeFailure(
      /\/api\/v2\/cart\/summary/,
      'pre-existing 502 from the monorepo gateway — unrelated to search-filters',
    );
    // 'aborted', not the default 'failed': a request the TEST abandons must not read as the app
    // failing — the runtime guard excuses net::ERR_ABORTED and nothing else.
    await page.route(THIRD_PARTY, (route) => route.abort('aborted'));

    await page.goto(HOST_ROUTE);

    await openMoreFilters(page);

    const applyButton = page.getByTestId('filters-more-apply');
    const spinner = page.getByTestId('filters-more-apply-loading');

    // Given: an answered draft — the button is carrying a real number.
    await clickChip(page, 0);
    await expect(applyButton).toHaveText(/\d/, { timeout: 15_000 });
    const answeredLabel = ((await applyButton.textContent()) ?? '').trim();

    // Hold the NEXT probe open, so the in-flight window is wide enough to observe. Without this
    // the local BE answers in tens of milliseconds and a regression would slip past unseen.
    const release = await holdNextProbe(page);

    try {
      // When: the draft changes.
      await clickChip(page, 1);

      // Then: the previous number is gone in the same render pass — before the probe answers,
      // and before the debounced request has even fired. This is the whole contract: the old
      // number must never render against the new draft.
      await expect(applyButton).toHaveText(COUNTLESS);
      await expect(spinner).toBeVisible();
      expect(((await applyButton.textContent()) ?? '').trim()).not.toBe(answeredLabel);
    } finally {
      await release();
    }

    // And: the new draft's own answer does put a number back.
    await expect(applyButton).toHaveText(/\d/, { timeout: 15_000 });
    await expect(spinner).toBeHidden();
  });
});

/**
 * Hosted on /leads on purpose (unlike the Requirement above): the Save-filter button only renders
 * for the `leads` entity config (`saveButton: true`) — MyCRM's `/my-leads` (orders entity) has
 * `saveButton: false` and never mounts it at all, so this contract can only prove out here.
 */
const LEADS_ROUTE = '/leads';

test.describe('Requirement: The chips-row Save-filter button SHALL enable on an applied search term', () => {
  test('Scenario: Submitted typed text enables the button', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);

    const searchBox = await openLeadsSettled(page);

    // Given: no structured filters — the whole chips row (Save filter included) does not mount at
    // all until a filter or a search is applied, so there is nothing to assert "disabled" against yet.
    // The search box is the readiness signal: only once it is on screen does "no Save button" mean
    // "no selection" rather than "page not rendered yet".
    const saveButton = page.getByTestId('selected-filters-save');
    await expect(saveButton).toHaveCount(0);

    // When: typed text is submitted (Enter), not just typed.
    await searchBox.fill('kingman');
    await searchBox.press('Enter');

    // Then: the search is applied (the chip renders) and the row mounts with the button enabled —
    // no shared-data assertion (no count, no specific lead) needed since the contract is the
    // button's own state.
    await expect(page.getByText('Search: kingman')).toBeVisible();
    await expect(saveButton).toBeEnabled();
  });

  test('Scenario: A picked suggestion enables the button', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    // Mocked, not real dev data: the contract is structural (no state/county derived from a pick),
    // and asserting a live ES row would tie this test to whatever stl-dev happens to contain today.
    await mockSuggestions(page, [{ type: 'single', label: 'City', display: 'Kingman, AZ', count: 1 }]);
    // Pointer pick below: the rows slide in with an enter animation, and a pointer click waits for
    // the target to hold still — under reduced motion the component switches that animation off
    // (its own `prefers-reduced-motion` block), which is exactly the setting a motion-sensitive user
    // would have, so the test drives a real configuration rather than forcing the click.
    await page.emulateMedia({ reducedMotion: 'reduce' });

    const searchBox = await openLeadsSettled(page);

    // Given: no structured filters, the dropdown showing the mocked City / Kingman, AZ row.
    const saveButton = page.getByTestId('selected-filters-save');
    await expect(saveButton).toHaveCount(0);
    await searchBox.fill('kingman');
    const row = page.getByTestId('search-suggestion-item').first();
    await expect(row).toBeVisible();

    // When: the user picks the row with the pointer — the primary entry path (`mousedown` →
    // `selectSuggestion`). The sibling request-contract test below takes the keyboard path, so both
    // entries the requirement names stay covered. `openLeadsSettled` waited for the first leads
    // response, so the banners that mount above the search box have already pushed the layout
    // into place and the row no longer moves out from under the click.
    await row.click();

    // Then: the chip carries the suggestion's DISPLAY text, no structured filter was added
    // (`Selected (N):` counts structured chips only, so a derived State/County chip would both
    // render and bump it), and the button is enabled.
    await expect(page.getByText('Search: Kingman, AZ')).toBeVisible();
    await expect(page.getByText('Selected (0):')).toBeVisible();
    await expect(saveButton).toBeEnabled();
  });

  test('Scenario: A picked suggestion is sent as the search text, not as State/County params', async ({
    page,
    allowRuntimeFailure,
  }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await mockSuggestions(page, [{ type: 'single', label: 'City', display: 'Kingman, AZ', count: 1 }]);

    const searchBox = await openLeadsSettled(page);

    // Given: no structured filters, the mocked row on screen.
    await expect(page.getByTestId('selected-filters-save')).toHaveCount(0);
    await searchBox.fill('kingman');
    await expect(page.getByTestId('search-suggestion-item').first()).toBeVisible();

    // Collect EVERY leads-list request the pick fires, not just the one that already looks right:
    // an FE that applied the pick as a search AND a derived state filter would issue a compliant
    // request and a violating sibling, and a wait keyed on the compliant one would never see it.
    const leadsRequests: string[] = [];
    page.on('request', (request) => {
      if (LEADS_LIST.test(request.url())) {
        leadsRequests.push(request.url());
      }
    });

    // When: the pick (keyboard path here — ArrowDown highlights the row, Enter applies it; it drives
    // the same `selectSuggestion()` as the pointer path proven in the sibling test). Wait for the
    // request that carries the picked text specifically: typing alone already fires a debounced
    // /leads/all for the raw "kingman" text, which a bare URL-pattern wait would accept.
    const [pickedRequest] = await Promise.all([
      page.waitForRequest((request) => LEADS_LIST.test(request.url()) && /search=Kingman/.test(request.url())),
      searchBox.press('ArrowDown').then(() => searchBox.press('Enter')),
    ]);

    // Then: `search` is EXACTLY the picked display text (not the typed prefix, not a trimmed city),
    // and no request from the pick derives state/county — that resolution is the backend query
    // dictionary's job (see the living spec's requirement text).
    expect(new URL(pickedRequest.url()).searchParams.get('search')).toBe('Kingman, AZ');
    expect(leadsRequests.length).toBeGreaterThan(0);
    for (const url of leadsRequests) {
      expect(url).not.toMatch(/[?&]state=/);
      expect(url).not.toMatch(/[?&]county_slugs=/);
    }
  });

  test('Scenario: A Combined row applied by a bare Enter enables the button', async ({
    page,
    allowRuntimeFailure,
  }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    // Combined row first, a single-category row second — a real query can auto-highlight the
    // second row by relevance, which would defeat "no row active"; the mock pins the precondition.
    await mockSuggestions(page, [
      { type: 'combined', label: 'Combined', display: 'Texas, Vacant', count: 1 },
      { type: 'single', label: 'State', display: 'Texas', count: 1 },
    ]);

    const searchBox = await openLeadsSettled(page);

    // Given: no structured filters; the input holds the text and the dropdown is open, with no row
    // arrow-key-highlighted.
    await expect(page.getByTestId('selected-filters-save')).toHaveCount(0);
    await searchBox.fill('texas vacant');
    await expect(page.getByTestId('search-suggestion-item').first()).toBeVisible();

    // When: a bare Enter — no ArrowDown was pressed, so activeIndex stays at its initial -1.
    await searchBox.press('Enter');

    // Then: the Combined row is applied implicitly (the component's own "no active row, but a
    // Combined suggestion exists for this text" branch), not a raw-text search for "texas vacant".
    await expect(searchBox).toHaveValue('Texas, Vacant');
    await expect(page.getByText('Search: Texas, Vacant')).toBeVisible();
    await expect(page.getByText('Selected (0):')).toBeVisible();
    await expect(page.getByTestId('selected-filters-save')).toBeEnabled();
  });
});

test.describe('Requirement: Results-bar toggles SHALL never surface as selected-filter chips', () => {
  test('Scenario: A deep link renders no True chip and a lit toggle', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);

    // Arm BEFORE navigating — the first leads-list response can land before `load` fires.
    const firstList = page.waitForResponse((response) => LEADS_LIST.test(response.url()));
    await page.goto('/leads?page=1&unholded=true&state=AL');
    const response = await firstList;

    // Then: the hydrated toggle still reaches the leads request unchanged.
    expect(response.url()).toContain('unholded=true');

    // Then: exactly one chip renders (Alabama), never a raw `True` chip.
    // Scoped to the chips row on purpose: "Alabama" also appears in the State select's own result
    // rows, so a page-wide text match is ambiguous and says nothing about the chip.
    const chipsRow = page.locator('app-selected-filters').filter({ hasText: 'Selected (1):' }).first();
    await expect(chipsRow).toBeVisible();
    await expect(chipsRow.locator('app-chip')).toHaveCount(1);
    await expect(chipsRow.locator('app-chip')).toHaveText(/Alabama/);
    await expect(chipsRow.getByText('True', { exact: true })).toHaveCount(0);

    // Then: the toggle itself is still restored ON from the raw URL value.
    await expect(page.getByRole('switch', { name: TOGGLE_NAME })).toHaveAttribute('aria-checked', 'true');
  });

  test('Scenario: A toggle-only deep link mounts no chips row and no badge', async ({
    page,
    allowRuntimeFailure,
  }) => {
    await excusePreExisting(page, allowRuntimeFailure);

    await page.goto('/leads?page=1&unholded=true');

    // Then: the switch still lights up from the raw value alone.
    await expect(page.getByRole('switch', { name: TOGGLE_NAME })).toHaveAttribute('aria-checked', 'true');

    // Then: no chips row at all — a toggle-only filter set counts as nothing selected.
    await expect(page.getByText(/Selected \(/)).toHaveCount(0);
    // Then: the "All filters" control carries no count badge (real testid, not a 0 fallback).
    await expect(page.getByTestId('filters-more-badge')).toHaveCount(0);
  });
});

/**
 * The top-row selects have no role/testid handle of their own (istl-select renders a div[role=button]
 * whose name is the placeholder), so the contract's "visible State/County/Status select" is located by its
 * form control name, scoped to the filter row's two grids, and counted by VISIBILITY, never by number of rows.
 */
const visibleTopSelect = (page: Page, control: string) =>
  page.locator(`app-search-filters .--top-grid istl-select[formcontrolname="${control}"]`).filter({ visible: true });

const visibleAllFilters = (page: Page) =>
  page.getByRole('button', { name: 'All filters' }).filter({ visible: true });

test.describe('Requirement: The top filter row SHALL show exactly one grid per viewport width', () => {
  test('Scenario: A phone width shows only the mobile grid', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);

    for (const size of [
      { width: 375, height: 812 },
      { width: 480, height: 800 },
    ]) {
      await page.setViewportSize(size);
      await openLeadsSettled(page);

      // Then: one of each, and Status (which lives inside All filters on a phone) is not on the row.
      await expect(visibleTopSelect(page, 'state')).toHaveCount(1);
      await expect(visibleTopSelect(page, 'county_slugs')).toHaveCount(1);
      await expect(visibleTopSelect(page, 'status')).toHaveCount(0);
      await expect(visibleAllFilters(page)).toHaveCount(1);

      // And: All filters sits UNDER the State/County pair and spans at least their combined width.
      const state = await visibleTopSelect(page, 'state').boundingBox();
      const county = await visibleTopSelect(page, 'county_slugs').boundingBox();
      const all = await visibleAllFilters(page).boundingBox();
      expect(state && county && all).toBeTruthy();
      expect(all!.y).toBeGreaterThanOrEqual(Math.max(state!.y + state!.height, county!.y + county!.height) - 1);
      expect(all!.width).toBeGreaterThanOrEqual(county!.x + county!.width - state!.x - 1);
    }
  });

  test('Scenario: A desktop width shows only the desktop grid', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 1280, height: 800 });
    await openLeadsSettled(page);

    await expect(visibleTopSelect(page, 'state')).toHaveCount(1);
    await expect(visibleTopSelect(page, 'county_slugs')).toHaveCount(1);
    await expect(visibleTopSelect(page, 'status')).toHaveCount(1);
    await expect(visibleAllFilters(page)).toHaveCount(1);

    // One row: every visible control shares the same top edge.
    const tops = await Promise.all(
      [
        visibleTopSelect(page, 'state'),
        visibleTopSelect(page, 'county_slugs'),
        visibleTopSelect(page, 'status'),
      ].map(async (l) => Math.round((await l.boundingBox())!.y)),
    );
    expect(new Set(tops).size).toBe(1);
  });
});

// A responsiveness guard, not proof of the reported scroll crash: that never reproduced in headless Chrome.
test.describe('Requirement: Scrolling the Lead Feed at a phone width SHALL stay responsive', () => {
  test('Scenario: A full scroll pins the bar once and raises no error', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    const pageErrors: string[] = [];
    page.on('pageerror', (error) => pageErrors.push(String(error)));

    await page.setViewportSize({ width: 375, height: 812 });
    await openLeadsSettled(page);

    // Count every insertion of the pinned compact bar from here on.
    await page.evaluate(() => {
      const w = window as unknown as { __compactInserts: number };
      w.__compactInserts = 0;
      new MutationObserver((records) => {
        for (const record of records) {
          record.addedNodes.forEach((node) => {
            if (
              node instanceof Element &&
              (node.matches('.search-filters__compact') || node.querySelector('.search-filters__compact'))
            ) {
              w.__compactInserts++;
            }
          });
        }
      }).observe(document.body, { childList: true, subtree: true });
    });

    const height = await page.evaluate(() => document.documentElement.scrollHeight);
    // A feed too short to scroll past the panel top would pass every assertion below vacuously.
    expect(height).toBeGreaterThan(812 * 2);
    const steps = 12;
    const ys = [
      ...Array.from({ length: steps + 1 }, (_, i) => Math.round((height * i) / steps)),
      ...Array.from({ length: steps + 1 }, (_, i) => Math.round((height * (steps - i)) / steps)),
    ];
    for (const y of ys) {
      await page.evaluate((top) => window.scrollTo(0, top), y);
      // The page must still answer a script evaluation within 2 seconds — a frozen renderer would not.
      const started = Date.now();
      const mounted = await page.evaluate(() => document.querySelectorAll('.search-filters__compact').length);
      expect(Date.now() - started).toBeLessThan(2000);
      expect(mounted).toBeLessThanOrEqual(1);
      await page.waitForTimeout(250);
    }

    const inserts = await page.evaluate(
      () => (window as unknown as { __compactInserts: number }).__compactInserts,
    );
    expect(inserts).toBeGreaterThanOrEqual(1);
    expect(inserts).toBeLessThanOrEqual(2);
    expect(pageErrors).toEqual([]);
  });
});

const compactBar = (page: Page) => page.locator('.search-filters__compact');

const visibleModeToggle = (page: Page) =>
  page.locator('app-filters-search [role="tablist"]').filter({ visible: true }).first();

const visibleSearchInput = (page: Page) =>
  page.locator('app-filters-search input[type="search"]').filter({ visible: true }).first();

/** The advanced-only prefix icon button; the text "Search" button is not labelled, so it never matches. */
const visiblePrefixSearch = (page: Page) => page.locator('button[aria-label="Search"]').filter({ visible: true });

async function boxOf(locator: ReturnType<Page['locator']>) {
  const box = await locator.boundingBox();
  expect(box).toBeTruthy();
  return box!;
}

const centreY = (box: { y: number; height: number }) => box.y + box.height / 2;

async function pinCompactBar(page: Page): Promise<void> {
  await page.evaluate(() => window.scrollTo(0, 1200));
  await expect(compactBar(page)).toBeVisible();
}

/** Tablet row: toggle beside the search box at the 214px design width, advanced box. */
async function expectTabletSearchRow(page: Page): Promise<void> {
  const toggle = await boxOf(visibleModeToggle(page));
  const input = await boxOf(visibleSearchInput(page));
  // The phone stack puts the toggle a full row above the box (~50px apart); one row keeps the centres level.
  expect(Math.abs(centreY(toggle) - centreY(input))).toBeLessThanOrEqual(4);
  expect(Math.abs(toggle.width - 214)).toBeLessThanOrEqual(1);
  await expect(visiblePrefixSearch(page)).toHaveCount(1);
}

test.describe('Requirement: The search row SHALL switch to its phone layout only at or below 767px', () => {
  test('Scenario: Pinned bar at 768px is one row', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 768, height: 900 });
    await openLeadsSettled(page);
    await pinCompactBar(page);

    await expectTabletSearchRow(page);
    // The Filters button sits on that same row, not level with a seam between two stacked rows.
    const filters = await boxOf(compactBar(page).getByRole('button', { name: 'All filters' }));
    const input = await boxOf(visibleSearchInput(page));
    expect(centreY(filters)).toBeGreaterThanOrEqual(input.y);
    expect(centreY(filters)).toBeLessThanOrEqual(input.y + input.height);
  });

  test('Scenario: Pinned bar at 769px and 767px is unchanged', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);

    await page.setViewportSize({ width: 769, height: 900 });
    await openLeadsSettled(page);
    await pinCompactBar(page);
    await expectTabletSearchRow(page);
    await expect(compactBar(page).getByRole('button', { name: 'All filters' })).toBeVisible();

    await page.setViewportSize({ width: 767, height: 900 });
    await openLeadsSettled(page);
    await pinCompactBar(page);
    // The sticky bar overrides the phone column stack: toggle and search box share one row.
    const phoneToggle = await boxOf(visibleModeToggle(page));
    const phoneInput = await boxOf(visibleSearchInput(page));
    expect(centreY(phoneToggle)).toBeGreaterThanOrEqual(phoneInput.y);
    expect(centreY(phoneToggle)).toBeLessThanOrEqual(phoneInput.y + phoneInput.height);
    await expect(compactBar(page).locator('.filters-search__segment-label').first()).toBeHidden();
    await expect(compactBar(page).getByRole('button', { name: 'All filters' })).toBeHidden();
    await expect(page.locator('app-filters-floating').getByRole('button', { name: /^All filters/ })).toBeVisible();
  });

  test('Scenario: Loose search row follows the same boundary', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);

    await page.setViewportSize({ width: 767, height: 900 });
    await openLeadsSettled(page);
    const toggle = await boxOf(visibleModeToggle(page));
    const input = await boxOf(visibleSearchInput(page));
    expect(toggle.y + toggle.height).toBeLessThanOrEqual(input.y + 1);
    await expect(visiblePrefixSearch(page)).toHaveCount(0);

    for (const width of [768, 769]) {
      await page.setViewportSize({ width, height: 900 });
      await openLeadsSettled(page);
      await expectTabletSearchRow(page);
    }
  });
});

async function openMoreFilters(page: Page): Promise<void> {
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
async function clickChip(page: Page, index: number): Promise<void> {
  const chip = page.locator('[data-testid^="chip-checkbox-"]').nth(index);
  await expect(chip).toBeAttached();
  // The <input> is visually replaced by its pill label, so click the label the user actually hits.
  await chip.locator('xpath=ancestor::label[1]').click();
}

/**
 * Intercept the next count probe and keep it unanswered until the returned function is called.
 * Returns a release that lets the real request through and removes the interception.
 */
async function holdNextProbe(page: Page): Promise<() => Promise<void>> {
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

/** The leads-list request the search box drives on /leads. */
const LEADS_LIST = /\/leads\/all\?/;

/** Accessible name of the results-bar toggle, curly quotes and all — the app renders them, not straight ones. */
const TOGGLE_NAME = 'Hide \u201con hold\u201d and \u201csold out\u201d';

/** The suggestions endpoint the search box calls while typing. */
const SUGGESTIONS = /\/search\/lead-suggestions/;

/** One suggestion row as the backend contract shapes it — nothing structured, display text only. */
interface SuggestionItem {
  type: 'combined' | 'single';
  label: string;
  display: string;
  count: number;
}

/**
 * The two excuses every /leads load needs: a pre-existing, unrelated monorepo-gateway 502, and the
 * third-party scripts a test abandons ('aborted', not 'failed', so the runtime guard reads them as
 * the test's doing rather than the app's).
 */
async function excusePreExisting(
  page: Page,
  allowRuntimeFailure: (pattern: RegExp, reason: string) => void,
): Promise<void> {
  allowRuntimeFailure(
    /\/api\/v2\/cart\/summary/,
    'pre-existing 502 from the monorepo gateway — unrelated to search-filters',
  );
  await page.route(THIRD_PARTY, (route) => route.abort('aborted'));
}

/** Answer the suggestions endpoint with a fixed row set so no test depends on live ES data. */
async function mockSuggestions(page: Page, items: SuggestionItem[]): Promise<void> {
  await page.route(SUGGESTIONS, (route) =>
    route.fulfill({ contentType: 'application/json', body: JSON.stringify({ items }) }),
  );
}

/**
 * Open /leads and return the visible search box once the page has settled: the first leads-list
 * response has landed, so the banners that mount above the search box (both gated on the user's
 * options) are in place and the layout no longer shifts under a pointer. The response wait is armed
 * BEFORE the navigation — that first response can land before `load`, and a wait armed afterwards
 * would then hang on a response that already went by. By type, not role — the input is a combobox
 * (aria-autocomplete) on dev and a plain searchbox on main; `type="search"` is the one stable handle.
 */
async function openLeadsSettled(page: Page) {
  const firstList = page.waitForResponse((response) => LEADS_LIST.test(response.url()));
  await page.goto(LEADS_ROUTE);
  await firstList;
  const searchBox = page.locator('input[type="search"]').filter({ visible: true }).first();
  await expect(searchBox).toBeVisible();
  return searchBox;
}

/** Scroll to an absolute Y and give the rAF-driven hide-on-scroll service and the observer a frame to react. */
async function scrollToY(page: Page, y: number): Promise<void> {
  await page.evaluate((top) => window.scrollTo(0, top), y);
  await page.evaluate(() => new Promise<void>((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve()))));
  await page.waitForTimeout(60);
}

/** Walks from the current position to `to` in `step`px moves, like a finger drag would. */
async function scrollInSteps(page: Page, to: number, step = 10): Promise<void> {
  let y = await page.evaluate(() => window.scrollY);
  while (Math.abs(to - y) > 0) {
    y = y < to ? Math.min(to, y + step) : Math.max(to, y - step);
    await scrollToY(page, y);
  }
}

/** The pin point is derived at runtime from the sentinel, never hard-coded: the banners above it vary per user. */
async function pinPointOf(page: Page): Promise<number> {
  return page.evaluate(() => {
    const sentinel = document.querySelector('.search-filters__sentinel')!;
    return Math.round(sentinel.getBoundingClientRect().top + window.scrollY);
  });
}

const barsHidden = (page: Page) => page.evaluate(() => document.body.classList.contains('bars-hidden'));

async function openLeadsPhone(page: Page, allowRuntimeFailure: Parameters<typeof excusePreExisting>[1]) {
  await excusePreExisting(page, allowRuntimeFailure);
  await page.setViewportSize({ width: 375, height: 812 });
  await openLeadsSettled(page);
  expect(await page.evaluate(() => document.documentElement.scrollHeight)).toBeGreaterThan(812 * 2);
}

test.describe('Requirement: The compact bar pins and unpins with a hysteresis band', () => {
  test('Scenario: Jiggling at the pin point flickers nothing', async ({ page, allowRuntimeFailure }) => {
    const pageErrors: string[] = [];
    page.on('pageerror', (error) => pageErrors.push(String(error)));
    await openLeadsPhone(page, allowRuntimeFailure);

    const pinPoint = await pinPointOf(page);
    await scrollToY(page, pinPoint);

    await page.evaluate(() => {
      const w = window as unknown as { __compactInserts: number; __barsChanges: number };
      w.__compactInserts = 0;
      w.__barsChanges = 0;
      new MutationObserver((records) => {
        for (const record of records) {
          record.addedNodes.forEach((node) => {
            if (
              node instanceof Element &&
              (node.matches('.search-filters__compact') || node.querySelector('.search-filters__compact'))
            ) {
              w.__compactInserts++;
            }
          });
        }
      }).observe(document.body, { childList: true, subtree: true });
      let hidden = document.body.classList.contains('bars-hidden');
      new MutationObserver(() => {
        const now = document.body.classList.contains('bars-hidden');
        if (now !== hidden) {
          hidden = now;
          w.__barsChanges++;
        }
      }).observe(document.body, { attributes: true, attributeFilter: ['class'] });
    });

    for (let i = 0; i < 8; i++) {
      await scrollToY(page, pinPoint + (i % 2 === 0 ? 16 : -16));
      await page.waitForTimeout(80);
    }
    await page.waitForTimeout(400);

    const counts = await page.evaluate(() => {
      const w = window as unknown as { __compactInserts: number; __barsChanges: number };
      return { inserts: w.__compactInserts, bars: w.__barsChanges };
    });
    expect(counts.inserts).toBeLessThanOrEqual(1);
    expect(counts.bars).toBeLessThanOrEqual(1);
    expect(pageErrors).toEqual([]);
  });

  test('Scenario: A deliberate scroll past the pin point still pins and hides', async ({
    page,
    allowRuntimeFailure,
  }) => {
    await openLeadsPhone(page, allowRuntimeFailure);

    const pinPoint = await pinPointOf(page);
    // Arrive from below: the hide-on-scroll service reads the way down as a hide, and an upward move
    // of the show distance puts the bars back, so the page really is "bars shown" 100px above the point.
    await scrollToY(page, pinPoint - 40);
    await scrollInSteps(page, pinPoint - 100);
    await expect.poll(() => barsHidden(page)).toBe(false);
    await expect(compactBar(page)).toHaveCount(0);
    expect(await barsHidden(page)).toBe(false);

    await scrollInSteps(page, pinPoint + 100);
    await expect(compactBar(page)).toBeVisible();
    expect(await barsHidden(page)).toBe(true);

    await scrollInSteps(page, pinPoint + 40);
    expect(await barsHidden(page)).toBe(false);

    await scrollInSteps(page, pinPoint - 60);
    await expect(compactBar(page)).toHaveCount(0);
    expect(await barsHidden(page)).toBe(false);
  });
});

test.describe('Requirement: Elements pinned to the bars ride with them', () => {
  test('Scenario: Compact bar rides with the header without a gap', async ({ page, allowRuntimeFailure }) => {
    await openLeadsPhone(page, allowRuntimeFailure);

    const pinPoint = await pinPointOf(page);
    await scrollInSteps(page, pinPoint + 60);
    await expect(compactBar(page)).toBeVisible();
    const header = page.locator('header.header').first();
    const bottomOf = async (locator: ReturnType<Page['locator']>) => {
      const box = await boxOf(locator);
      return box.y + box.height;
    };

    await scrollInSteps(page, pinPoint + 180);
    await expect.poll(() => barsHidden(page)).toBe(true);
    // the translate transitions: poll until it settles instead of sleeping
    await expect.poll(async () => bottomOf(header)).toBeLessThanOrEqual(0);
    await expect.poll(async () => Math.abs((await boxOf(compactBar(page))).y)).toBeLessThanOrEqual(1);

    await scrollInSteps(page, pinPoint + 140);
    await expect.poll(() => barsHidden(page)).toBe(false);
    await expect.poll(async () => Math.abs((await bottomOf(header)) - 60)).toBeLessThanOrEqual(1);
    await expect.poll(async () => Math.abs((await boxOf(compactBar(page))).y - 60)).toBeLessThanOrEqual(1);
  });

  test('Scenario: Floating pill rides with the bottom nav', async ({ page, allowRuntimeFailure }) => {
    await openLeadsPhone(page, allowRuntimeFailure);

    const pinPoint = await pinPointOf(page);
    await scrollInSteps(page, pinPoint + 60);
    const pill = page.locator('app-filters-floating .filters-floating');
    await expect(pill).toBeVisible();
    const nav = page.locator('app-bottom-nav');

    await scrollInSteps(page, pinPoint + 180);
    await expect.poll(() => barsHidden(page)).toBe(true);
    await expect.poll(async () => (await boxOf(pill)).y).toBeGreaterThanOrEqual(812);

    await scrollInSteps(page, pinPoint + 140);
    await expect.poll(() => barsHidden(page)).toBe(false);
    await expect
      .poll(async () => Math.abs((await boxOf(nav)).y - ((await boxOf(pill)).y + (await boxOf(pill)).height) - 8))
      .toBeLessThanOrEqual(1);
  });

  test('Scenario: Keyboard focus on a riding control brings the bars back', async ({ page, allowRuntimeFailure }) => {
    await openLeadsPhone(page, allowRuntimeFailure);

    const pinPoint = await pinPointOf(page);
    const sort = page.locator('app-filters-floating').getByRole('button', { name: 'Sort By' });
    const hideBars = async () => {
      await scrollInSteps(page, pinPoint + 60);
      await scrollInSteps(page, pinPoint + 180);
      await expect.poll(() => barsHidden(page)).toBe(true);
    };
    // Parks focus on the tab-order neighbour of the pill (`offset` -1 = before Sort, +3 = the second control after Filter) without
    // scrolling; the neighbour sits outside the bars and their riding elements, so it never reveals them.
    const parkOnNeighbour = (offset: number) =>
      page.evaluate((delta) => {
        const tabbable = Array.from(document.querySelectorAll<HTMLElement>('a[href], button, input, select, textarea, [tabindex]')).filter(
          (el) => el.tabIndex >= 0 && !(el as HTMLButtonElement).disabled && el.checkVisibility({ visibilityProperty: true }),
        );
        const first = tabbable.findIndex((el) => el.closest('app-filters-floating'));
        tabbable[first + delta].focus({ preventScroll: true });
      }, offset);

    await scrollInSteps(page, pinPoint + 60);
    await expect(sort).toBeVisible();

    // Positive: a real Tab press from the control before the pill lands on Sort while the bars are hidden.
    await parkOnNeighbour(-1);
    await hideBars();
    await page.keyboard.press('Tab');
    await expect(sort).toBeFocused();
    await expect.poll(() => barsHidden(page)).toBe(false);
    await expect.poll(async () => (await boxOf(sort)).y).toBeLessThan(812);
    // The button carries a 0.3s transition, so the outline is read once it has settled.
    const outline = () =>
      sort.evaluate((el) => {
        const style = getComputedStyle(el);
        return { width: style.outlineWidth, style: style.outlineStyle, focusVisible: el.matches(':focus-visible') };
      });
    await expect.poll(outline).toEqual({ width: '2px', style: 'solid', focusVisible: true });

    // Negative: a real Shift+Tab from the second control after the pill onto the first one (both lead-list
    // controls, outside the bars) leaves the bars hidden.
    await page.evaluate(() => (document.activeElement as HTMLElement | null)?.blur());
    await parkOnNeighbour(3);
    await hideBars();
    await page.keyboard.press('Shift+Tab');
    const landedOutside = await page.evaluate(() => {
      const el = document.activeElement;
      return !!el && el !== document.body && !el.closest('app-filters-floating, app-bottom-nav, app-header-new');
    });
    expect(landedOutside).toBe(true);
    expect(await barsHidden(page)).toBe(true);
  });
});

test.describe('Requirement: Onboarding hints show once per browser', () => {
  test('Scenario: AI-input hint appears on the leads page once', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    // Clear the remembered keys before the app boots — but only on the FIRST load of this tab.
    // sessionStorage survives the reload below, so the reload sees the key the app itself stored.
    await page.addInitScript(() => {
      if (!sessionStorage.getItem('e2e-hint-keys-cleared')) {
        sessionStorage.setItem('e2e-hint-keys-cleared', '1');
        localStorage.removeItem('ai-highlight-input');
        localStorage.removeItem('ai-highlight-save-filter');
      }
    });

    await openLeadsSettled(page);
    await page.getByRole('tab', { name: 'AI Search mode' }).click();

    // Then: the hint opens, anchored in the overlay, with its dismiss button.
    const hint = page.getByRole('status', { name: 'AI mode' });
    await expect(hint).toBeVisible();
    await hint.getByRole('button', { name: 'Got it' }).click();
    await expect(hint).toHaveCount(0);
    expect(await page.evaluate(() => localStorage.getItem('ai-highlight-input'))).toBe('1');

    // And: a reload (AI mode persists) does not show it again.
    await page.reload();
    await expect(page.getByRole('tab', { name: 'AI Search mode' })).toBeVisible();
    await expect(page.getByRole('status', { name: 'AI mode' })).toHaveCount(0);
  });
});

test.describe('Requirement: Classic search tooltip copy', () => {
  test('Scenario: Info button opens the popover with the copy', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await openLeadsSettled(page);
    await page.getByRole('tab', { name: 'Classic mode' }).click();

    await page.getByRole('button', { name: 'Info' }).click();

    // The category list is role-based (searchHintWords) — assert the sentence's structure, not its words.
    const popover = page.getByRole('dialog');
    await expect(popover).toBeVisible();
    await expect(popover).toContainText('Need multiple filters? Use AI mode');
    await expect(popover).toContainText(/Search by one category at a time:\s*\S.*\./);
    await expect(popover).not.toContainText('county, city, property type, or seller motivation');

    await page.keyboard.press('Escape');
    await expect(page.getByRole('dialog')).toHaveCount(0);
  });
});

test.describe('Requirement: Leaflet styles travel with map components', () => {
  test('Scenario: Lead card map on /leads renders styled tiles', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await openLeadsSettled(page);

    // The first card that offers a map — structural pick, no specific lead.
    const openMap = page.getByRole('button', { name: 'Open map' }).first();
    await expect(openMap).toBeVisible({ timeout: 20_000 });
    await openMap.click();

    // The requirement is about the leaflet stylesheet, so its own classes are the right handle.
    const map = page.locator('.leaflet-container').first();
    await expect(map).toBeVisible();
    await expect(map).toHaveCSS('overflow', 'hidden');
    await expect(page.locator('.leaflet-tile-loaded').first()).toBeVisible({ timeout: 20_000 });
    await expect(map.locator('.leaflet-control-zoom')).toBeVisible();
    // Overflow can come from a component's own scss; absolute-positioned panes and controls only exist
    // when leaflet.css itself is in the document, so they prove the carrier delivered it.
    await expect(map.locator('.leaflet-map-pane')).toHaveCSS('position', 'absolute');
    await expect(map.locator('.leaflet-top.leaflet-left')).toHaveCSS('position', 'absolute');
  });
});

test.describe('Requirement: AI search help popover', () => {
  test('Scenario: Help click opens and × closes', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 1440, height: 900 });
    await openLeadsSettled(page);
    await page.getByRole('tab', { name: 'AI Search mode' }).click();

    const help = page.getByRole('button', { name: 'Help' });
    const dialog = page.getByRole('dialog').filter({ hasText: 'How AI search works?' });
    await expect(help).toHaveAttribute('aria-haspopup', 'dialog');

    // Click Help -> dialog opens, expanded, focus moves inside it.
    await help.click();
    await expect(dialog).toBeVisible();
    await expect(help).toHaveAttribute('aria-expanded', 'true');
    await expect
      .poll(() => page.evaluate(() => !!document.activeElement?.closest('[data-testid="hint-popover"]')))
      .toBe(true);

    // × closes it and hands focus back to Help.
    await dialog.getByTestId('hint-popover-close').click();
    await expect(dialog).toHaveCount(0);
    await expect(help).toHaveAttribute('aria-expanded', 'false');
    await expect(help).toBeFocused();

    // Escape closes it too, with the same focus return.
    await help.click();
    await expect(dialog).toBeVisible();
    await page.keyboard.press('Escape');
    await expect(dialog).toHaveCount(0);
    await expect(help).toBeFocused();
  });
});
