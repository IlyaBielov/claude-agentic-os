import { test, expect, asRole } from '../fixtures/test.js';
import type { Page } from '@playwright/test';
import { excusePreExisting, openLeadsSettled } from './search-filters.helpers.js';

/**
 * ISTL-7767 (second round): the pinned filter card stays painted (no placeholder, no visibility hiding).
 */

test.use(asRole('wholesaler'));

const card = (page: Page) => page.getByTestId('filter-card');

async function scrollSettled(page: Page, y: number): Promise<void> {
  await page.evaluate((top) => window.scrollTo(0, top), y);
  await page.evaluate(
    () => new Promise<void>((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve()))),
  );
  await page.waitForTimeout(250);
}

/** Walk in 10px moves, like a finger drag, so the hide-on-scroll service reads a real downward scroll. */
async function walkTo(page: Page, to: number): Promise<void> {
  let y = await page.evaluate(() => window.scrollY);
  while (y !== to) {
    y = y < to ? Math.min(to, y + 10) : Math.max(to, y - 10);
    await page.evaluate((top) => window.scrollTo(0, top), y);
    await page.evaluate(
      () => new Promise<void>((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve()))),
    );
  }
  await page.waitForTimeout(300);
}

const pinPointOf = (page: Page) =>
  page.evaluate(() => {
    const sentinel = document.querySelector('.search-filters__sentinel')!;
    return Math.round(sentinel.getBoundingClientRect().top + window.scrollY);
  });

/** Everything the "painted card" contract is about, read in one evaluation. */
const paintOf = (page: Page) =>
  page.evaluate(() => {
    const c = document.querySelector('[data-testid=filter-card]')!;
    const bar = document.querySelector('.search-filters__compact');
    const filters = c.querySelector('.search-filters__filters');
    const chips = c.querySelector('.search-filters__selected-filters');
    const rect = c.getBoundingClientRect();
    return {
      barBottom: bar ? bar.getBoundingClientRect().bottom : null,
      cardTop: rect.top,
      cardHeight: rect.height,
      cardAbsTop: rect.top + window.scrollY,
      cardBg: getComputedStyle(c).backgroundColor,
      filtersVisibility: filters ? getComputedStyle(filters).visibility : null,
      chipsVisibility: chips ? getComputedStyle(chips).visibility : null,
      scrollHeight: document.documentElement.scrollHeight,
    };
  });

async function expectPaintedUnderBar(page: Page) {
  await expect(page.locator('.search-filters__compact')).toBeVisible();
  const paint = await paintOf(page);
  expect(paint.filtersVisibility).toBe('visible');
  if (paint.chipsVisibility !== null) expect(paint.chipsVisibility).toBe('visible');
  expect(paint.cardBg).not.toBe('rgba(0, 0, 0, 0)');
  expect(paint.cardBg).not.toBe('transparent');
  expect(paint.cardHeight).toBeGreaterThan(100);
  // nothing but the bar between the viewport top and the card: the card starts above the bar's bottom
  expect(paint.cardTop).toBeLessThan(paint.barBottom!);
  return paint;
}

test.describe('Requirement: The filter card yields to the pinned compact bar without a layout jump', () => {
  test('Scenario: No blank band under the pinned bar', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    for (const [width, height] of [
      [375, 812],
      [425, 820],
    ]) {
      await page.setViewportSize({ width, height });
      await openLeadsSettled(page);
      const pin = await pinPointOf(page);
      await walkTo(page, pin - 40);
      await walkTo(page, pin + 80);
      await expectPaintedUnderBar(page);
    }
  });

  test('Scenario: The card height holds at the pin instant', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 375, height: 812 });
    await openLeadsSettled(page);
    const pin = await pinPointOf(page);
    await walkTo(page, pin - 40);
    await expect(page.locator('.search-filters__compact')).toHaveCount(0);
    const before = await paintOf(page);
    const yBefore = await page.evaluate(() => window.scrollY);
    await walkTo(page, pin + 40);
    await expect(page.locator('.search-filters__compact')).toBeVisible();
    const after = await paintOf(page);
    const yAfter = await page.evaluate(() => window.scrollY);
    expect(Math.abs(after.cardHeight - before.cardHeight)).toBeLessThanOrEqual(1);
    // The card keeps its place in the document too (nothing above it moved).
    expect(Math.abs(after.cardAbsTop - before.cardAbsTop)).toBeLessThanOrEqual(1);
    expect(yAfter - yBefore).toBe(80);
  });

  test('Scenario: Every host keeps the painted card', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    for (const [width, height] of [
      [375, 812],
      [425, 820],
    ]) {
      await page.setViewportSize({ width, height });
      // a filter chip applied through the deep link: the selected-filters band renders without driving the modal
      await page.goto('/my-leads?jv_statuses=opened');
      await expect(card(page).getByText('Selected (1)')).toBeVisible();
      await page.waitForTimeout(800);
      const pin = await pinPointOf(page);
      await walkTo(page, pin - 40);
      await walkTo(page, pin + 80);
      const paint = await expectPaintedUnderBar(page);
      expect(paint.chipsVisibility).toBe('visible');
    }
  });

  test('Scenario: More Filters stays reachable while pinned', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 375, height: 812 });

    // /leads: the floating pill's Filter button
    await openLeadsSettled(page);
    let pin = await pinPointOf(page);
    await walkTo(page, pin - 40);
    await walkTo(page, pin + 120);
    await expect(page.locator('.search-filters__compact')).toBeVisible();
    // the pill rides in from below the viewport once the bars come back (a short move up)
    await walkTo(page, pin + 60);
    await page.locator('app-filters-floating').getByRole('button', { name: /all filters/i }).click();
    await expect(page.getByTestId('filters-more-apply')).toBeVisible();

    // /my-leads: the compact bar's Filters button
    await page.goto('/my-leads');
    await page.waitForTimeout(1500);
    pin = await pinPointOf(page);
    await walkTo(page, pin - 40);
    await walkTo(page, pin + 80);
    await expect(page.locator('.search-filters__compact')).toBeVisible();
    await page.locator('.search-filters__compact').getByRole('button', { name: /filters/i }).first().click();
    await expect(page.getByTestId('filters-more-apply')).toBeVisible();
  });
});
