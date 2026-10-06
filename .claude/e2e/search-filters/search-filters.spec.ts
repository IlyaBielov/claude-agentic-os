import { test, expect, asRole } from '../fixtures/test.js';
import type { Page } from '@playwright/test';
import {
  COUNTLESS,
  HOST_ROUTE,
  LEADS_LIST,
  THIRD_PARTY,
  boxOf,
  clickChip,
  compactBar,
  excusePreExisting,
  holdNextProbe,
  openLeadsSettled,
  openMoreFilters,
} from './search-filters.helpers.js';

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

/** Answer the suggestions endpoint with a fixed row set so no test depends on live ES data. */
async function mockSuggestions(page: Page, items: SuggestionItem[]): Promise<void> {
  await page.route(SUGGESTIONS, (route) =>
    route.fulfill({ contentType: 'application/json', body: JSON.stringify({ items }) }),
  );
}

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

const visibleModeToggle = (page: Page) =>
  page.locator('app-filters-search [role="tablist"]').filter({ visible: true }).first();

const visibleSearchInput = (page: Page) =>
  page.locator('app-filters-search input[type="search"]').filter({ visible: true }).first();

/** The advanced-only prefix icon button; the text "Search" button is not labelled, so it never matches. */
const visiblePrefixSearch = (page: Page) => page.locator('button[aria-label="Search"]').filter({ visible: true });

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
