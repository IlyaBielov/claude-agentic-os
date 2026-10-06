import { test, expect, asRole } from '../fixtures/test.js';
import type { Request } from '@playwright/test';

/**
 * Capability: search-suggestions  ->  .claude/specs/search-suggestions/spec.md
 *
 * Every `test()` title is a Requirement or Scenario name from that living spec, verbatim
 * (this ticket's requirement lands there at /dev-spec-sync). That is the link between prose
 * truth and executable truth: rename one, `/dev-e2e heal` notices the other.
 *
 * Data discipline: the local BE reads the SHARED stl-dev database, so nothing here asserts a
 * row count or a specific lead. The contract under test is STRUCTURAL — "no suggestions
 * request is issued and the table's own list request carries the typed text" — which holds
 * for any dataset. The sibling Scenario "LeadFeed keeps its suggestions dropdown" is NOT
 * automated here: it rides live dev-data content (the dropdown's matches) and stays `manual`.
 */

test.use(asRole('wholesaler'));

/** MyCRM's own search box — the `orders` entity config disables suggestions. */
const HOST_ROUTE = '/my-leads';

/** The suggestions endpoint that must NEVER fire on this page. */
const SUGGESTIONS = /\/search\/lead-suggestions/;

/** The orders list request the typed text must reach instead. */
const ORDERS_SEARCH = /\/orders\/all\?.*\bsearch=/;

/** Third-party analytics/assets the page pulls in. Not this app, and Chrome's ORB blocks them anyway. */
const THIRD_PARTY = /(hs-scripts\.com|speed-to-lead-test\.s3\.amazonaws\.com)/;

test.describe('Requirement: The MyCRM search box runs without suggestions', () => {
  test('Scenario: MyCRM shows only the filtered table', async ({ page, allowRuntimeFailure }) => {
    // Pre-existing, unrelated monorepo-gateway fault present on every /my-leads load.
    allowRuntimeFailure(
      /\/api\/v2\/cart\/summary/,
      'pre-existing 502 from the monorepo gateway — unrelated to search-suggestions',
    );
    // 'aborted', not the default 'failed': a request the TEST abandons must not read as the app
    // failing — the runtime guard excuses net::ERR_ABORTED and nothing else.
    await page.route(THIRD_PARTY, (route) => route.abort('aborted'));

    const suggestionRequests: Request[] = [];
    page.on('request', (request) => {
      if (SUGGESTIONS.test(request.url())) {
        suggestionRequests.push(request);
      }
    });

    await page.goto(HOST_ROUTE);

    // By type, not role: the input is a plain searchbox on main and a combobox (aria-autocomplete)
    // on dev, and the page's mat-selects are comboboxes too — `type=search` is the one stable handle.
    const searchBox = page.locator('input[type="search"]').filter({ visible: true }).first();

    // When: the user types a 3-character query and the debounce window elapses.
    // Predicate, not the bare regex: the first /orders/all request may carry a partial term
    // (`search=a`) if a keystroke straddles the debounce — wait for the one with the full text.
    const ordersSearchRequest = page.waitForRequest(
      (request) => ORDERS_SEARCH.test(request.url()) && request.url().includes('search=aus'),
    );
    await searchBox.click();
    await searchBox.pressSequentially('aus');
    await page.waitForTimeout(600);

    // Then: the orders list request carries the typed text — the table itself filtered...
    const ordersRequest = await ordersSearchRequest;
    expect(ordersRequest.url()).toContain('search=aus');

    // ...while no suggestions request was ever issued...
    expect(suggestionRequests).toHaveLength(0);

    // ...and no suggestions dropdown rendered.
    await expect(page.getByRole('listbox', { name: 'Search suggestions' })).toHaveCount(0);

    // And: blurring and refocusing the still-populated input does not open the gated path either
    // (the focus-refetch suggestions request is disabled the same way as the typing one).
    await page.keyboard.press('Tab');
    await searchBox.click();
    await page.waitForTimeout(600);
    expect(suggestionRequests).toHaveLength(0);
    await expect(page.getByRole('listbox', { name: 'Search suggestions' })).toHaveCount(0);
  });
});

test.describe('Requirement: The suggestions panel fits the viewport and scrolls internally', () => {
  // Game Mode on the shared wholesaler account redirects /leads and hangs the suite — this
  // Requirement needs /leads, so it signs in as a role that carries no Game Mode flag.
  test.use(asRole('company-owner'));
  test.use({ viewport: { width: 1280, height: 720 } });

  const RECENT_SEARCHES_KEY = 'stl-recent-searches:lead-search';
  const RECENT_SEARCHES: readonly string[] = [
    'Los Angeles',
    'Miami Beach',
    'Phoenix Solar',
    'Austin Roofing',
    'Denver HVAC',
  ];

  // Ten rows is the measured overflow point at 1280x720 (a 7-row panel still fits under the
  // viewport-derived cap) — mocked so the scenario never depends on how many categories the
  // shared stl-dev dataset happens to match today.
  const SUGGESTION_ITEMS: ReadonlyArray<{
    type: 'combined' | 'single';
    label: string;
    display: string;
    count: number;
  }> = [
    { type: 'combined', label: 'Combined results', display: 'Roofing services', count: 42 },
    { type: 'single', label: 'City', display: 'Los Angeles, CA', count: 120 },
    { type: 'single', label: 'City', display: 'Austin, TX', count: 87 },
    { type: 'single', label: 'County', display: 'Miami-Dade, FL', count: 65 },
    { type: 'single', label: 'County', display: 'Maricopa, AZ', count: 54 },
    { type: 'single', label: 'State', display: 'Texas', count: 300 },
    { type: 'single', label: 'State', display: 'Florida', count: 250 },
    { type: 'single', label: 'Seller motivation', display: 'Financial reasons', count: 33 },
    { type: 'single', label: 'Seller motivation', display: 'Relocation', count: 21 },
    { type: 'single', label: 'Property type', display: 'Single family', count: 410 },
  ];

  test('Scenario: Recent Searches is reachable by scrolling the panel, not the page', async ({
    page,
    allowRuntimeFailure,
  }) => {
    // Pre-existing, unrelated faults present on every /leads load in this dev environment —
    // neither is caused by this component.
    allowRuntimeFailure(
      /\/api\/v2\/cart\/summary/,
      'pre-existing 502 from the monorepo gateway — unrelated to search-suggestions',
    );
    allowRuntimeFailure(
      /favicon-test\.png/,
      'app.component hardcodes the favicon href to environment.domain (:4200) regardless of the origin under test',
    );

    // Same third-party abort as the MyCRM scenario above — HubSpot's chat script is
    // net::ERR_BLOCKED_BY_ORB in this environment and would otherwise fail the runtime guard.
    await page.route(THIRD_PARTY, (route) => route.abort('aborted'));

    await page.route(SUGGESTIONS, (route) =>
      route.fulfill({ json: { items: SUGGESTION_ITEMS } }),
    );
    // Seeded before the app boots — RecentSearchesStore reads this synchronously on init.
    await page.addInitScript(
      ([key, entries]) => localStorage.setItem(key, JSON.stringify(entries)),
      [RECENT_SEARCHES_KEY, RECENT_SEARCHES] as const,
    );

    await page.goto('/leads');

    // Given: /leads with a query that returns several suggestion rows and stored recent searches.
    const searchBox = page.getByRole('combobox');
    await searchBox.click();
    const suggestionsResponse = page.waitForResponse(SUGGESTIONS);
    await searchBox.pressSequentially('roof');
    await suggestionsResponse;

    const panel = page.getByTestId('search-suggestions');
    await expect(panel).toBeVisible();
    // Settle before measuring/scrolling: computing panel geometry a beat too early (before the
    // mocked response has painted) aims the wheel at stale coordinates and the panel misses it —
    // a test-harness flake, not an app bug, hit while verifying this fix by hand.
    await expect
      .poll(() => panel.evaluate((el) => el.scrollHeight > el.clientHeight))
      .toBe(true);

    // When: the user wheels over the open panel.
    const panelBox = await panel.boundingBox();
    if (!panelBox) throw new Error('suggestions panel has no layout box');
    await page.mouse.move(panelBox.x + panelBox.width / 2, panelBox.y + panelBox.height / 2);
    await page.mouse.wheel(0, 400);

    // Then: the panel's bottom edge stays inside the viewport...
    const viewport = page.viewportSize();
    if (!viewport) throw new Error('no viewport size for this page');
    const panelBoxAfter = await panel.boundingBox();
    expect(panelBoxAfter).not.toBeNull();
    expect(panelBoxAfter!.y + panelBoxAfter!.height).toBeLessThanOrEqual(viewport.height);

    // ...the panel scrolled to reveal the Recent Searches rows and the footer...
    await expect(page.getByTestId('recent-search-item').first()).toBeInViewport();
    await expect(page.getByText('Press Enter to search')).toBeInViewport();

    // ...window.scrollY stays 0...
    expect(await page.evaluate(() => window.scrollY)).toBe(0);

    // ...and the sticky compact bar is never mounted.
    await expect(page.locator('.search-filters__compact')).toHaveCount(0);
  });
});
