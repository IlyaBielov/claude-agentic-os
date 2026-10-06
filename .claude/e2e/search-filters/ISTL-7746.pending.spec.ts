import { test, expect, asRole } from '../fixtures/test.js';
import type { Page } from '@playwright/test';
import { boxOf, compactBar, excusePreExisting, openLeadsSettled } from './search-filters.helpers.js';

/**
 * PENDING — ISTL-7746's tests for the search-filters capability, authored before its PR is merged.
 * Runs only under `e2e.sh run search-filters --key ISTL-7746`; /dev-spec-sync ISTL-7746 promotes it to
 * `ISTL-7746.spec.ts` in the same step that folds the delta into `.claude/specs/search-filters/spec.md`.
 * MODIFIED «Scrolling the Lead Feed at a phone width SHALL stay responsive» is carried whole: promotion
 * replaces that describe by name, as spec-sync replaces the requirement.
 */

test.use(asRole('wholesaler'));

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
