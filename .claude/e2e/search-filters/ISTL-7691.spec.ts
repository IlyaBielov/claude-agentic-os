import { test, expect, asRole } from '../fixtures/test.js';
import type { Page } from '@playwright/test';
import { openMoreFilters, THIRD_PARTY } from './search-filters.helpers.js';

/**
 * PENDING — ISTL-7691: modal multi-select lists open in the modal flow + reveal on open.
 * Runs only under `e2e.sh run search-filters --key ISTL-7691`; /dev-spec-sync promotes it with the delta.
 */

test.use(asRole('admin'));

test.beforeEach(async ({ page }) => {
  await page.route(THIRD_PARTY, (route) => route.abort('aborted'));
});

/** Sub-pixel tolerance: the panel sits flush against the body edge (1px border → 0.2px fraction). */
const EPS = 1;

const rects = (page: Page, section: string) =>
  page.evaluate((testId) => {
    const sec = document.querySelector(`[data-testid="${testId}"]`)!;
    const body = sec.querySelector('.stl-select__body')!;
    const footer = document.querySelector('.filters-more__footer')!.getBoundingClientRect();
    const p = body.getBoundingClientRect();
    const cx = footer.left + footer.width / 2;
    const cy = footer.top + footer.height / 2;
    const hit = document.elementFromPoint(cx, cy);
    return {
      panelBottom: p.bottom,
      footerTop: footer.top,
      position: getComputedStyle(body).position,
      hitIsApply: !!hit?.closest('[data-testid="filters-more-apply"]'),
    };
  }, section);

async function openIssuesTags(page: Page) {
  await page.goto('/issues');
  await openMoreFilters(page);
  const section = page.getByTestId('filters-field-tags');
  await expect(section).toBeVisible();
  await section.scrollIntoViewIfNeeded();
  return section;
}

test.describe('Modal multi-select lists open inside the modal flow', () => {
  test('Tags list opens in the flow on My Tickets', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 720 });
    const section = await openIssuesTags(page);
    await section.locator('.stl-select__head').click();
    await expect(section.locator('.stl-select__body')).toBeVisible();
    await expect(section.locator('.stl-select__search input')).toBeVisible();
    await page.waitForTimeout(500);
    const r = await rects(page, 'filters-field-tags');
    expect(r.position).toBe('static');
    expect(r.panelBottom).toBeLessThanOrEqual(r.footerTop + EPS);
    expect(r.hitIsApply).toBe(true);
  });

  test('Multi-select ticking keeps the list open and applies on Show results', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 720 });
    const section = await openIssuesTags(page);
    await section.locator('.stl-select__head').click();
    const options = section.locator('.stl-select-option');
    await expect(options.first()).toBeVisible();
    await options.nth(0).click();
    await expect(section.locator('.stl-select__body')).toBeVisible();
    await options.nth(1).click();
    await expect(section.locator('.stl-select__body')).toBeVisible();
    await expect(section.locator('.stl-select-option.active')).toHaveCount(2);
    await page.locator('.filters-more__body').click({ position: { x: 4, y: 4 } });
    await expect(section.locator('.stl-select__body')).toHaveCount(0);
    await expect(section.locator('.stl-select__result')).toContainText(',');
    const req = page.waitForRequest((r) => /\/issues\/all\?/.test(r.url()) && /[?&]tags=/.test(r.url()) && !/limit=1\b/.test(r.url()));
    await page.getByTestId('filters-more-apply').click();
    const url = new URL((await req).url());
    expect(url.searchParams.get('tags')!.split(',').filter(Boolean)).toHaveLength(2);
  });

  test('Providers list opens in the flow on Lead Hub', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 720 });
    await page.goto('/lead-hub');
    await openMoreFilters(page);
    const section = page.getByTestId('filters-field-providers');
    await section.scrollIntoViewIfNeeded();
    const include = page.getByTestId('filters-field-hub_type_include');
    const before = (await include.boundingBox())!.y;
    await section.locator('.stl-select__head').click();
    await expect(section.locator('.stl-select__body')).toBeVisible();
    await page.waitForTimeout(500);
    const r = await rects(page, 'filters-field-providers');
    expect(r.position).toBe('static');
    expect(r.panelBottom).toBeLessThanOrEqual(r.footerTop + EPS);
    expect(r.hitIsApply).toBe(true);
    const after = (await include.boundingBox())!.y;
    expect(after).toBeGreaterThan(before);
    await section.locator('.stl-select-option').first().click();
    await expect(section.locator('.stl-select__body')).toBeVisible();
    await expect(page.getByTestId('filters-field-provider_types')).toHaveCount(0);
  });

  test('Dropdowns outside the modal are unchanged', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 720 });
    await page.goto('/lead-hub');
    const state = page.locator('istl-select').filter({ hasText: 'State' }).first();
    await expect(state).toBeVisible();
    const y0 = await page.evaluate(() => window.scrollY);
    await state.locator('.stl-select__head').click();
    const body = state.locator('.stl-select__body');
    await expect(body).toBeVisible();
    await expect(body).toHaveCSS('position', 'absolute');
    expect(await page.evaluate(() => window.scrollY)).toBe(y0);
    // State is a multi-select: a pick keeps it open as before; an outside click dismisses it.
    await state.locator('.stl-select-option').first().click();
    await expect(body).toBeVisible();
    await expect(body).toHaveCSS('position', 'absolute');
    await page.mouse.click(5, 5);
    await expect(body).toHaveCount(0);
  });
});

test.describe('An in-flow select reveals its list when it opens', () => {
  test('A list opened below the fold is scrolled into view', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 600 });
    await page.goto('/issues');
    await openMoreFilters(page);
    const modalBody = page.locator('.filters-more__body');
    await modalBody.evaluate((el) => (el.scrollTop = 0));
    const section = page.getByTestId('filters-field-tags');
    await expect(section).toBeAttached();
    const before = await modalBody.evaluate((el) => el.scrollTop);
    const y0 = await page.evaluate(() => window.scrollY);
    await section.locator('.stl-select__head').click();
    await expect(section.locator('.stl-select__body')).toBeVisible();
    await page.waitForTimeout(600);
    const m = await page.evaluate(() => {
      const b = document.querySelector('.filters-more__body') as HTMLElement;
      const p = document.querySelector('[data-testid="filters-field-tags"] .stl-select__body')!.getBoundingClientRect();
      const r = b.getBoundingClientRect();
      return { top: b.scrollTop, inside: p.top >= r.top - 1 && p.bottom <= r.bottom + 1 };
    });
    expect(m.top).toBeGreaterThan(before);
    expect(m.inside).toBe(true);
    expect(await page.evaluate(() => window.scrollY)).toBe(y0);
  });
});
