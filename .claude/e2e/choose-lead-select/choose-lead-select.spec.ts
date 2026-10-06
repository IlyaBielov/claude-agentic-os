import { test, expect, asRole } from '../fixtures/test.js';
import type { Page, Route } from '@playwright/test';

/**
 * Capability: choose-lead-select -> .claude/specs/choose-lead-select/spec.md
 * (new capability, seeded by ISTL-7629's hotfix for the "selected lead disappears once the
 * virtual scroll unloads its row" bug on the Lead Refund choose-lead select).
 *
 * Every `test()` title is a Requirement/Scenario name from work/ISTL-7629/scenarios.md, verbatim
 * — the link `/dev-e2e heal` uses if either side is renamed.
 *
 * Data discipline: the orders list endpoint (`orders/all`) is route-mocked with 13 synthetic
 * orders so the suite never depends on a real stl-dev account having >=12 refund-eligible
 * orders (most don't). The issue-submission endpoint (`issues`) is captured and fulfilled
 * locally here — NEVER forwarded, or every run of this suite opens a real Zendesk ticket.
 *
 * The sibling Closer Program host (same `choose-lead-select` capability, different component)
 * stays `verify·manual` (work/ISTL-7629/verify.md) — it needs the monorepo's `:3001` up, which
 * this suite should not depend on. The keyboard-reachability scenario below (added in the round-2
 * review-fix pass, B1) IS a structural DOM contract — aria-activedescendant never pointing at the
 * hidden anchor — so it lives here as a durable test rather than staying a one-off manual check.
 *
 * ⚠ Response-envelope trap (found verifying this ticket): v1's `/orders/all` (used here) returns
 * `{docs, totalDocs}` (`IOrdersResponse`, `orders.service.ts`). The Closer Program host's v2
 * endpoint (`/api/v2/closer-program/contract/eligible-orders`) returns `{items, totalDocs}`
 * instead (`IEligibleOrdersResponse`, `closer-program.service.ts`) — copying this file's mock
 * body into a v2 suite renders every option silently empty, with NO console error at all. Keep
 * the envelope key (`docs` vs `items`) in mind if a Closer Program suite is added here.
 *
 * ⚠ Route-handler trap (found verifying this ticket with playwright-cli, general lesson): a
 * route handler that can return without calling `route.fulfill()`/`route.continue()`/
 * `route.fallback()` leaves that request — and every later request matching the same pattern —
 * hanging forever, with no console error and no timeout to point at the cause. Every handler
 * below fulfills or falls back unconditionally on every code path.
 */

test.use(asRole('wholesaler'));

const ORDERS_PATTERN = '**/orders/all*';
const ISSUES_PATTERN = '**/issues';

/** Pre-existing, unrelated monorepo-gateway fault present on this app's shell on every load. */
const CART_SUMMARY = /\/api\/v2\/cart\/summary/;
/** A hardcoded absolute favicon probe pointing at :4200 — unrelated to whatever port serves this suite. */
const FAVICON_PROBE = /localhost:4200\/favicon-test\.png/;
/** Third-party analytics scripts this page's shell pulls in — not this app, unrelated to choose-lead-select. */
const THIRD_PARTY_ASSETS = /(hs-scripts\.com|speed-to-lead-test\.s3\.amazonaws\.com)/;

function buildOrder(i: number) {
  return {
    _id: `order-${i}`,
    displayed_name: `Test Lead ${i}`,
    city: `City${i}`,
    state: 'TX',
    price: 100 + i,
    status: 'completed',
    lock_price: false,
  };
}

/** 13 rows — enough for the CDK virtual scroll to unload row 11's DOM node when it is not open. */
const ORDERS = Array.from({ length: 13 }, (_, i) => buildOrder(i));
/** The order at index 11 — the position this whole capability exists to keep selectable. */
const ORDER_11 = ORDERS[11];

/**
 * v1 envelope: `{docs, totalDocs}` — see the file-level comment above before reusing this shape
 * against a v2 (Closer Program) endpoint, whose envelope key is `items`, not `docs`.
 */
async function fulfillOrders(route: Route): Promise<void> {
  const url = new URL(route.request().url());
  const search = url.searchParams.get('search')?.toLowerCase() ?? null;
  const docs = search
    ? ORDERS.filter((order) => order.displayed_name.toLowerCase().includes(search))
    : ORDERS;
  await route.fulfill({ json: { docs, totalDocs: docs.length, page: 1, limit: 20 } });
}

/** Navigates to Create Ticket, mocks the orders list, and selects the "Lead Refund" category —
 *  the shared starting point every scenario below needs before the choose-lead select exists. */
async function openLeadRefund(page: Page): Promise<void> {
  await page.route(ORDERS_PATTERN, fulfillOrders);
  await page.goto('/issue-create');
  await page.getByRole('radio', { name: /^Lead Refund/ }).click();
}

/** The choose-lead combobox trigger — same accessible name on both mount and after selection. */
function chooseLeadCombobox(page: Page) {
  return page.getByRole('combobox', { name: /Select a lead/ });
}

/**
 * Once an order is selected, the hidden `*-choose-lead-selected-anchor` option (display:none, kept
 * alive so the mat-select's selection model survives virtual-scroll unload) shares its accessible
 * name with the real, visible option row — `getByRole('option', { name })` alone is ambiguous
 * (strict-mode violation) any time a selection already exists. `:visible` is the disambiguator,
 * not text/nth-child, and it is exactly the property the anchor is REQUIRED to have (never shown,
 * never duplicated) — see "No selection renders the placeholder and no anchor" in the living spec.
 */
function visibleOption(page: Page, name: string | RegExp) {
  return page.getByRole('option', { name }).and(page.locator(':visible'));
}

/**
 * Scrolls the open choose-lead panel with a real mouse wheel — CDK virtual scroll only renders a
 * window of rows, so this must be an actual scroll (not a jump to an index) to exercise the same
 * code path a user hits when picking a lead below the fold.
 */
async function scrollToOption(page: Page, name: string, maxTicks = 12) {
  const listbox = page.getByRole('listbox', { name: /Select a lead/ });
  const option = visibleOption(page, new RegExp(name));
  for (let tick = 0; tick < maxTicks; tick++) {
    if (await option.isVisible().catch(() => false)) {
      return option;
    }
    await listbox.hover();
    await page.mouse.wheel(0, 100);
  }
  await expect(option).toBeVisible();
  return option;
}

test.beforeEach(({ allowRuntimeFailure }) => {
  allowRuntimeFailure(
    CART_SUMMARY,
    'pre-existing 502 from the monorepo gateway — unrelated to choose-lead-select',
  );
  allowRuntimeFailure(FAVICON_PROBE, 'hardcoded :4200 favicon probe — unrelated to this ticket/port');
  allowRuntimeFailure(THIRD_PARTY_ASSETS, 'third-party analytics assets unrelated to choose-lead-select');
});

test.describe('Requirement: Selection at a low list position survives at runtime', () => {
  test('Scenario: Select position 11 by scrolling', async ({ page }) => {
    await openLeadRefund(page);

    const combobox = chooseLeadCombobox(page);
    await combobox.click();
    const option = await scrollToOption(page, 'Test Lead 11');
    await option.click();

    // Then: the field shows that lead's label after the panel closes.
    await expect(combobox).toContainText('Test Lead 11');
    await expect(combobox).toContainText('City11, TX $111');

    // On reopen: its row is visible and marked selected — scrolled into view WITHOUT the test
    // scrolling again, which is the fix's "scrollToIndex on open" behavior.
    await combobox.click();
    const reopened = visibleOption(page, 'Test Lead 11');
    await expect(reopened).toBeVisible();
    await expect(reopened).toHaveAttribute('aria-selected', 'true');
  });

  test('Scenario: Select via search then wait for the auto-clear', async ({ page }) => {
    await openLeadRefund(page);

    const combobox = chooseLeadCombobox(page);
    await combobox.click();
    const firstPick = await scrollToOption(page, 'Test Lead 11');
    await firstPick.click();
    await expect(combobox).toContainText('Test Lead 11');

    await combobox.click();
    const searchBox = page.getByRole('textbox', { name: 'dropdown search' });
    // `ngx-mat-select-search`'s input lives inside a `<mat-option disabled>` wrapper, so
    // Playwright's actionability check sees it as not-enabled for a plain `.click()`/`.fill()`
    // (confirmed while verifying this ticket by hand). A native `focus()` sidesteps that check —
    // exactly like a real user tabbing into it — and real key events do the rest.
    await searchBox.evaluate((el: HTMLElement) => el.focus());

    const searchRequest = page.waitForRequest(
      (request) => request.url().includes('/orders/all') && request.url().includes('search=Test'),
    );
    await page.keyboard.type('Test Lead 11');
    await searchRequest;

    const searchedOption = visibleOption(page, 'Test Lead 11');
    await searchedOption.click();
    await expect(combobox).toContainText('Test Lead 11');

    // Then: the auto-clear round trip (search cleared -> full list refetched) fires after the
    // panel closes and must not wipe the trigger's label.
    await page.waitForTimeout(600);
    await expect(combobox).toContainText('Test Lead 11');
    await expect(combobox).toContainText('City11, TX $111');
  });
});

test.describe('Requirement: Refund ticket carries the selected lead', () => {
  test('Scenario: Submit after selecting position 11', async ({ page }) => {
    await openLeadRefund(page);

    const combobox = chooseLeadCombobox(page);
    await combobox.click();
    const option = await scrollToOption(page, 'Test Lead 11');
    await option.click();

    await page.getByRole('radio', { name: 'Sold / Under Contract' }).click();
    await page
      .getByLabel(/Describe your refund reason in detail/)
      .fill('Lead was already sold before I could reach them.');

    await page.route(ISSUES_PATTERN, async (route) => {
      if (route.request().method() !== 'POST') {
        await route.fallback();
        return;
      }
      // Captured, never `route.continue()`'d — forwarding this would open a real Zendesk ticket
      // on every run of this suite.
      await route.fulfill({ status: 201, json: { _id: 'mock-issue-1', status: 'open' } });
    });
    const issuesRequest = page.waitForRequest(
      (request) => request.url().endsWith('/issues') && request.method() === 'POST',
    );

    await page.getByRole('button', { name: 'Create Ticket' }).click();

    const body = (await issuesRequest).postDataJSON();
    expect(body).toMatchObject({
      entity_name: 'orders',
      is_refund: true,
      entity_id: ORDER_11._id,
    });
  });
});

test.describe('Requirement: Keyboard navigation never lands on the hidden selected-order anchor', () => {
  test('Scenario: End key skips the anchor once the selected row scrolls back out of view', async ({
    page,
  }) => {
    // 50 rows (vs. the 13-row default fixture) so there is real distance between the selection
    // and the top of the list, closer to the reviewer's original repro than the smallest case.
    const manyOrders = Array.from({ length: 50 }, (_, i) => buildOrder(i));
    await page.route(ORDERS_PATTERN, async (route) => {
      const url = new URL(route.request().url());
      const search = url.searchParams.get('search')?.toLowerCase() ?? null;
      const docs = search
        ? manyOrders.filter((order) => order.displayed_name.toLowerCase().includes(search))
        : manyOrders;
      await route.fulfill({ json: { docs, totalDocs: docs.length, page: 1, limit: 20 } });
    });
    await page.goto('/issue-create');
    await page.getByRole('radio', { name: /^Lead Refund/ }).click();

    const combobox = chooseLeadCombobox(page);
    await combobox.click();
    const option = await scrollToOption(page, 'Test Lead 11');
    await option.click();

    // Reopen — onOpenChange's own scroll-to-selection renders row 11 again.
    await combobox.click();
    await expect(visibleOption(page, 'Test Lead 11')).toBeVisible();

    // Scroll the open panel back to the top (one large wheel delta, clamped by the viewport) so
    // row 11 unloads and the hidden anchor becomes the sole DOM match for the selected value
    // again — the exact state the failing input needs.
    const listbox = page.getByRole('listbox', { name: /Select a lead/ });
    await listbox.hover();
    await page.mouse.wheel(0, -5000);
    await expect(page.getByRole('option', { name: /Test Lead 0\b/ })).toBeVisible();
    await expect(page.getByRole('option', { name: /Test Lead 11\b/ })).toHaveCount(0);

    // When: End is pressed — before the fix, ActiveDescendantKeyManager's default skip predicate
    // only skips disabled options while the panel is CLOSED, so the hidden anchor (last in
    // content order whenever a selection exists) could become aria-activedescendant with nothing
    // visible or announced.
    await page.keyboard.press('End');

    // Then: whatever option is now active is a real, VISIBLE option — never the hidden anchor.
    const activeId = await combobox.getAttribute('aria-activedescendant');
    expect(activeId).toBeTruthy();
    const activeOption = page.locator(`#${activeId}`);
    await expect(activeOption).toBeVisible();
    await expect(activeOption).not.toHaveAttribute(
      'data-testid',
      'issue-create-choose-lead-selected-anchor',
    );
  });
});
