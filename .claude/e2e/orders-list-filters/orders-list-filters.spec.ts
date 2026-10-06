import { test, expect, asRole } from '../fixtures/test.js';
import type { Page } from '@playwright/test';

/**
 * Capability: orders-list-filters  ->  .claude/specs/orders-list-filters/spec.md
 *
 * Every `test()` title is a Requirement or Scenario name from that living spec, verbatim.
 *
 * Structural only: this does NOT assert a row count or a specific order (the local BE reads the
 * SHARED stl-dev database). The contract is "a day far enough in the past is selectable, a day in
 * the future is not" — true regardless of which orders this account happens to have.
 */

test.use(asRole('wholesaler'));

const HOST_ROUTE = '/my-leads';

/** Third-party analytics/assets the page pulls in. Not this app, and Chrome's ORB blocks them anyway. */
const THIRD_PARTY = /(hs-scripts\.com|speed-to-lead-test\.s3\.amazonaws\.com)/;

test.describe('Requirement: Orders date range has no minimum date', () => {
  test('Scenario: Days older than 60 days are selectable', async ({ page, allowRuntimeFailure }) => {
    // Pre-existing 502 from the monorepo gateway on every /my-leads load, unrelated to this capability
    // — same fault excused in search-filters.spec.ts.
    allowRuntimeFailure(
      /\/api\/v2\/cart\/summary/,
      'pre-existing 502 from the monorepo gateway — unrelated to orders-list-filters',
    );
    await page.route(THIRD_PARTY, (route) => route.abort('aborted'));

    await page.goto(HOST_ROUTE);

    await openMoreFilters(page);
    await openDateRangePicker(page);

    // Page the calendar back three months so the visible grid sits well past the 60-day cutoff.
    const previousMonth = page.getByRole('button', { name: 'Previous month' });
    for (let i = 0; i < 3; i++) {
      await previousMonth.click();
    }

    const calendarCells = page.locator('.mat-calendar-body-cell');
    await expect(calendarCells.first()).toBeVisible();

    const cellCount = await calendarCells.count();
    expect(cellCount).toBeGreaterThan(0);

    // Structural, dataset-independent: EVERY day in a month that sits wholly >60 days in the past
    // must be selectable — none of them may carry the disabled state.
    const disabledCells = page.locator('.mat-calendar-body-cell.mat-calendar-body-disabled');
    await expect(disabledCells).toHaveCount(0);

    // And the maximum (today) is still enforced, proving the guard tightened to `minDateOverride`
    // only — it did not also drop the max-date ceiling. Proven date-independently via Material's
    // calendar navigation, which disables "Next month" whenever the active view already contains
    // `max` — asserting a disabled future CELL instead would false-RED on the last day of a month,
    // when the current month has no future cells left to disable.
    const nextMonth = page.getByRole('button', { name: 'Next month' });
    for (let i = 0; i < 3; i++) {
      await nextMonth.click();
    }
    await expect(nextMonth).toBeDisabled();
  });
});

async function openMoreFilters(page: Page): Promise<void> {
  // Two identical triggers exist (desktop grid + mobile grid); exactly one is ever visible.
  await page
    .getByRole('button', { name: 'All filters' })
    .filter({ visible: true })
    .first()
    .click();

  await expect(page.getByTestId('filters-more-apply')).toBeVisible();
}

/** Opens the orders "Date range" section's calendar overlay via the shield trigger. */
async function openDateRangePicker(page: Page): Promise<void> {
  const section = page.getByTestId('filters-field-date_range');
  await expect(section).toBeVisible();
  await section.getByRole('button').first().click();
  await expect(page.locator('.mat-calendar-body')).toBeVisible();
}
