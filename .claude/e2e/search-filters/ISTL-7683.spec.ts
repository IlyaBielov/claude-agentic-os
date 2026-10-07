import { test, expect, asRole } from '../fixtures/test.js';
import type { Page } from '@playwright/test';
import { COUNTLESS, HOST_ROUTE, THIRD_PARTY, clickChip, holdNextProbe, openMoreFilters } from './search-filters.helpers.js';

/**
 * PENDING — ISTL-7683's tests for the search-filters capability, authored before its PR is merged.
 * Runs only under `e2e.sh run search-filters --key ISTL-7683`; /dev-spec-sync ISTL-7683 promotes it to
 * `ISTL-7683.spec.ts` in the same step that folds the delta into `.claude/specs/search-filters/spec.md`.
 * MODIFIED «Show results button with live count» is carried whole (promotion replaces that describe by name).
 */

test.use(asRole('wholesaler'));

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

/** The GTM custom events pushed to window.dataLayer from `fromIndex` on, flattened to name + properties. */
type CapturedEvent = { name: string; props: Record<string, unknown> };

async function dataLayerLength(page: Page): Promise<number> {
  return page.evaluate(() => ((window as unknown as { dataLayer?: unknown[] }).dataLayer ?? []).length);
}

async function captureCustomEvents(page: Page, fromIndex = 0): Promise<CapturedEvent[]> {
  return page.evaluate((from) => {
    const layer = ((window as unknown as { dataLayer?: Record<string, unknown>[] }).dataLayer ?? []).slice(from);
    return layer
      .filter((e) => e['event'] === 'custom_event')
      .map((e) => ({
        name: String(e['event_name']),
        props: (e['event_properties'] ?? {}) as Record<string, unknown>,
      }));
  }, fromIndex);
}

async function openFiltersOnMyLeads(page: Page, allowRuntimeFailure: (p: RegExp, r: string) => void) {
  allowRuntimeFailure(/\/api\/v2\/cart\/summary/, 'pre-existing 502 from the monorepo gateway — unrelated');
  await page.route(THIRD_PARTY, (route) => route.abort('aborted'));
  await page.goto(HOST_ROUTE);
  await openMoreFilters(page);
}

test.describe('Requirement: More Filters chip choices are reported as filter_choice_selected', () => {
  test('Scenario: A chip click reports the choice without a count', async ({ page, allowRuntimeFailure }) => {
    await openFiltersOnMyLeads(page, allowRuntimeFailure);
    const from = await dataLayerLength(page);

    await clickChip(page, 0);
    await expect
      .poll(async () => (await captureCustomEvents(page, from)).filter((e) => e.name === 'filter_choice_selected').length)
      .toBe(1);

    const events = await captureCustomEvents(page, from);
    const choice = events.find((e) => e.name === 'filter_choice_selected')!;
    expect(choice.props).toHaveProperty('filter_name');
    expect(choice.props).toHaveProperty('filter_value');
    expect(choice.props['filter_type']).toBe('predefined');
    expect(choice.props).not.toHaveProperty('leads_found');
    expect(events.filter((e) => e.name === 'filter_applied')).toHaveLength(0);
  });
});

test.describe('Requirement: Filter events carry the host entity\'s analytics category', () => {
  test('Scenario: /my-leads filters report my_crm', async ({ page, allowRuntimeFailure }) => {
    await openFiltersOnMyLeads(page, allowRuntimeFailure);
    const from = await dataLayerLength(page);

    await clickChip(page, 0);
    await page.getByTestId('filters-more-apply').click();
    await expect
      .poll(async () => (await captureCustomEvents(page, from)).filter((e) => e.name === 'filter_applied').length)
      .toBeGreaterThan(0);

    const events = await captureCustomEvents(page, from);
    for (const name of ['filter_apply_click', 'filter_applied']) {
      const hit = events.find((e) => e.name === name);
      expect(hit, name).toBeDefined();
      expect(hit!.props['event_category']).toBe('my_crm');
    }
    expect(events.filter((e) => e.props['event_category'] === 'leadfeed')).toHaveLength(0);
  });
});

test.describe('Requirement: filter_applied is reported from the list response for every filtered request', () => {
  test('Scenario: A modal-promoted apply is reported from the response', async ({ page, allowRuntimeFailure }) => {
    await openFiltersOnMyLeads(page, allowRuntimeFailure);
    const from = await dataLayerLength(page);

    await clickChip(page, 0);
    const ordersResponse = page.waitForResponse(
      (r) => /\/orders\/all\?/.test(r.url()) && !/\blimit=1\b/.test(r.url()),
    );
    await page.getByTestId('filters-more-apply').click();
    await ordersResponse;
    await expect
      .poll(async () => (await captureCustomEvents(page, from)).filter((e) => e.name === 'filter_applied').length)
      .toBe(1);

    const events = await captureCustomEvents(page, from);
    const names = events.map((e) => e.name);
    expect(names.indexOf('filter_apply_click')).toBeGreaterThanOrEqual(0);
    expect(names.indexOf('filter_applied')).toBeGreaterThan(names.indexOf('filter_apply_click'));
    const applied = events.find((e) => e.name === 'filter_applied')!;
    expect(applied.props).toHaveProperty('filters_count');
    expect(typeof applied.props['leads_found']).toBe('number');
  });
});
