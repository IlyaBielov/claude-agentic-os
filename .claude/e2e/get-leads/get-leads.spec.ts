import { test, expect } from '../fixtures/test.js';
import type { Locator } from '@playwright/test';

/**
 * Capability: get-leads  →  .claude/specs/get-leads/spec.md
 *
 * Every `test()` title is a Requirement or Scenario name from that living spec, verbatim.
 * That is the link between prose truth and executable truth: rename one, `/dev-e2e heal`
 * notices the other.
 */

const PAGE_GREY = 'rgb(237, 239, 243)'; // --color-bg #EDEFF3

test.describe('Requirement: Guest Homepage Footer Seam Is Uniform Grey', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/homepage?page=1');
    await expect(page.getByText(/All Rights Reserved/i)).toBeVisible();
  });

  test('Scenario: No white strip between pagination and footer', async ({ page }) => {
    const footer = page.locator('.footer__layout');
    await expect(footer).toBeVisible();

    // The footer may legitimately paint nothing of its own; what must never happen is a
    // white band. So assert the colour that actually reaches the eye, not the declared one.
    expect(await paintedBackground(footer)).toBe(PAGE_GREY);
  });

  test('Scenario: No visible border line above the footer', async ({ page }) => {
    const footer = page.locator('.footer__layout');
    const borderTop = await footer.evaluate((el) => {
      const cs = getComputedStyle(el);
      return { width: cs.borderTopWidth, style: cs.borderTopStyle };
    });

    expect(borderTop.width, 'footer border-top width').toBe('0px');
    expect(borderTop.style, 'footer border-top style').toBe('none');
  });

  test('Scenario: Footer background matches the page background', async ({ page }) => {
    const footerBg = await paintedBackground(page.locator('.footer__layout'));
    const pageBg = await page
      .locator('.homepage')
      .evaluate((el) => getComputedStyle(el).backgroundColor);

    expect(footerBg, 'footer vs page background').toBe(pageBg);
    expect(pageBg).toBe(PAGE_GREY);
  });
});

/**
 * The colour a viewer actually sees behind an element: its own background, or — when that
 * is transparent — the nearest ancestor that paints one. A transparent footer over a grey
 * page is correct; a transparent footer over white is the bug this requirement exists for.
 */
async function paintedBackground(locator: Locator): Promise<string> {
  return locator.evaluate((el: Element) => {
    let node: Element | null = el;
    while (node) {
      const bg = getComputedStyle(node).backgroundColor;
      if (bg && bg !== 'transparent' && !/^rgba\(0, 0, 0, 0\)$/.test(bg)) return bg;
      node = node.parentElement;
    }
    return 'rgb(255, 255, 255)'; // nothing painted anywhere: the canvas is white
  });
}
