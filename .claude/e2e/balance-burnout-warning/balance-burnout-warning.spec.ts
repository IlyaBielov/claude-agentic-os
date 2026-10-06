import { test, expect, asRole } from '../fixtures/test.js';
import type { Locator, Page } from '@playwright/test';

/**
 * Capability: balance-burnout-warning  ->  .claude/specs/balance-burnout-warning/spec.md
 *
 * `describe`/`test` titles are Requirement/Scenario names from ISTL-7565's scenarios.md, verbatim
 * (the living capability spec itself is written by /dev-spec-sync after the PR merges). These four
 * are the `verify·e2e` rows of that ticket's spec map — the ones that need a running app rather than
 * a component-harness spec, and durable enough to survive the ticket (no shared stl-dev data, no
 * Figma comparison, no DB read-back).
 *
 * Role: `wholesaler`. Every assertion is structural (geometry, ARIA state, focus) so it holds
 * regardless of this account's actual balance figures.
 */

test.use(asRole('wholesaler'));

const NARROW = { width: 390, height: 844 };
const NARROWEST = { width: 320, height: 844 };

test.beforeEach(async ({ page, allowRuntimeFailure }) => {
  // Known pre-existing faults, unrelated to this feature — see .claude/e2e/README.md conventions
  // and ISTL-7565's own verify.md (rounds 1-6): a monorepo gateway 502 on an unrelated cart endpoint,
  // and a hardcoded :4200 dev-harness favicon probe that 4-digit-refuses on every worktree port.
  allowRuntimeFailure(/\/api\/v2\/cart\/summary/, 'pre-existing 502 from the monorepo gateway, unrelated to header wallet');
  allowRuntimeFailure(/favicon-test\.png|localhost:4200/, 'hardcoded :4200 dev-harness reference, unrelated to this app');
  allowRuntimeFailure(/ERR_BLOCKED_BY_ORB.*hs-scripts\.com/, 'HubSpot widget script blocked by ORB, unrelated to this page');

  await page.setViewportSize(NARROW);
  await page.goto('/');
  await expect(page.getByTestId('wallet-money-balance')).toBeVisible({ timeout: 30_000 });
});

test.describe('Narrow header Add-funds call to action', () => {
  test('CTA sits on its own row beneath the pill', async ({ page }) => {
    // Exactly one CTA in the DOM — the desktop pill's own in-pill two-line button (same
    // testid, gated by the opposite `isMobile()` branch) must not also be rendered.
    const cta = page.getByTestId('wallet-add-funds');
    await expect(cta).toHaveCount(1);
    await expect(cta).toBeVisible();

    const pill = await pillRect(page);
    const ctaRect = await rectOf(cta);

    // On its own row directly beneath the pill.
    expect(ctaRect.top, 'CTA top must sit at/after the pill bottom').toBeGreaterThanOrEqual(pill.bottom - 0.5);
    // Spans the same inner width as the pill.
    expect(Math.abs(ctaRect.width - pill.width), 'CTA width vs pill width').toBeLessThanOrEqual(1);
    expect(ctaRect.height, 'CTA height').toBeGreaterThanOrEqual(40);

    const style = await cta.evaluate((el) => getComputedStyle(el).borderRadius);
    expect(style).toBe('10px');

    const singleLine = await cta.evaluate((el) => el.scrollHeight <= el.clientHeight + 1);
    expect(singleLine, 'CTA label must render on a single line').toBe(true);
  });

  test('CTA label survives the narrowest viewport', async ({ page }) => {
    await page.setViewportSize(NARROWEST);

    const cta = page.getByTestId('wallet-add-funds');
    await expect(cta).toBeVisible();

    const overflow = await cta.evaluate((el) => ({
      scrollWidth: el.scrollWidth,
      clientWidth: el.clientWidth,
      scrollHeight: el.scrollHeight,
      clientHeight: el.clientHeight,
    }));
    expect(overflow.scrollWidth, 'CTA label must not overflow horizontally').toBeLessThanOrEqual(
      overflow.clientWidth,
    );
    expect(overflow.scrollHeight <= overflow.clientHeight + 1, 'CTA label stays on one line').toBe(true);

    const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
    expect(pageWidth, 'no page-level horizontal overflow at 320px').toBeLessThanOrEqual(320);
  });
});

test.describe('Sale leads balance explainer popup', () => {
  test('Keyboard open', async ({ page }) => {
    const trigger = page.getByTestId('sale-leads-info-trigger');
    await trigger.focus();
    await page.keyboard.press('Enter');

    await expect(page.getByRole('dialog')).toBeVisible();
    await expect(trigger).toHaveAttribute('aria-expanded', 'true');
  });

  test('Esc closes and restores focus', async ({ page }) => {
    const trigger = page.getByTestId('sale-leads-info-trigger');
    await trigger.focus();
    await page.keyboard.press('Enter');
    await expect(page.getByRole('dialog')).toBeVisible();

    await page.keyboard.press('Escape');

    await expect(page.getByRole('dialog')).not.toBeVisible();
    // Focus restore is deferred a macrotask by the component (see
    // sale-leads-info-popover.component.ts) — toBeFocused() polls until it lands.
    await expect(trigger).toBeFocused();
  });
});

type Rect = { top: number; bottom: number; left: number; right: number; width: number; height: number };

async function rectOf(locator: Locator): Promise<Rect> {
  return locator.evaluate((el) => {
    const { top, bottom, left, right, width, height } = el.getBoundingClientRect();
    return { top, bottom, left, right, width, height };
  });
}

/**
 * The pill is not named by class in the contract — it is "the element holding
 * wallet-money-balance/wallet-sale-leads-balance". Found generically as their closest common
 * ancestor rather than hardcoding `.header-balance__main`, so a class rename doesn't heal this test
 * for the wrong reason.
 */
async function pillRect(page: Page): Promise<Rect> {
  return page.evaluate(() => {
    const money = document.querySelector('[data-testid="wallet-money-balance"]');
    const sale = document.querySelector('[data-testid="wallet-sale-leads-balance"]');
    if (!money || !sale) throw new Error('pill segments (wallet-money-balance / wallet-sale-leads-balance) not found');
    let el: Element | null = money;
    while (el && !el.contains(sale)) el = el.parentElement;
    if (!el) throw new Error('no common ancestor found for the pill segments');
    const { top, bottom, left, right, width, height } = el.getBoundingClientRect();
    return { top, bottom, left, right, width, height };
  });
}
