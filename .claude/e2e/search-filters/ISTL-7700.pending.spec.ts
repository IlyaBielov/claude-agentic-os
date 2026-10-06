import { test, expect, asRole } from '../fixtures/test.js';
import { excusePreExisting, openLeadsSettled } from './search-filters.helpers.js';

/**
 * PENDING — ISTL-7700's tests for the search-filters capability, authored before its PR is merged.
 * Runs only under `e2e.sh run search-filters --key ISTL-7700`; /dev-spec-sync ISTL-7700 promotes it to
 * `ISTL-7700.spec.ts` in the same step that folds the delta into `.claude/specs/search-filters/spec.md`.
 * MODIFIED «Classic search tooltip copy» is carried whole (promotion replaces that describe by name).
 */

test.use(asRole('wholesaler'));

test.describe('Requirement: Onboarding hints show once per browser', () => {
  test('Scenario: AI-input hint appears on the leads page once', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    // Clear the remembered keys before the app boots — but only on the FIRST load of this tab.
    // sessionStorage survives the reload below, so the reload sees the key the app itself stored.
    await page.addInitScript(() => {
      if (!sessionStorage.getItem('e2e-hint-keys-cleared')) {
        sessionStorage.setItem('e2e-hint-keys-cleared', '1');
        localStorage.removeItem('ai-highlight-input');
        localStorage.removeItem('ai-highlight-save-filter');
      }
    });

    await openLeadsSettled(page);
    await page.getByRole('tab', { name: 'AI Search mode' }).click();

    // Then: the hint opens, anchored in the overlay, with its dismiss button.
    const hint = page.getByRole('status', { name: 'AI mode' });
    await expect(hint).toBeVisible();
    await hint.getByRole('button', { name: 'Got it' }).click();
    await expect(hint).toHaveCount(0);
    expect(await page.evaluate(() => localStorage.getItem('ai-highlight-input'))).toBe('1');

    // And: a reload (AI mode persists) does not show it again.
    await page.reload();
    await expect(page.getByRole('tab', { name: 'AI Search mode' })).toBeVisible();
    await expect(page.getByRole('status', { name: 'AI mode' })).toHaveCount(0);
  });
});

test.describe('Requirement: Classic search tooltip copy', () => {
  test('Scenario: Info button opens the popover with the copy', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await openLeadsSettled(page);
    await page.getByRole('tab', { name: 'Classic mode' }).click();

    await page.getByRole('button', { name: 'Info' }).click();

    // The category list is role-based (searchHintWords) — assert the sentence's structure, not its words.
    const popover = page.getByRole('dialog');
    await expect(popover).toBeVisible();
    await expect(popover).toContainText('Need multiple filters? Use AI mode');
    await expect(popover).toContainText(/Search by one category at a time:\s*\S.*\./);
    await expect(popover).not.toContainText('county, city, property type, or seller motivation');

    await page.keyboard.press('Escape');
    await expect(page.getByRole('dialog')).toHaveCount(0);
  });
});

test.describe('Requirement: Leaflet styles travel with map components', () => {
  test('Scenario: Lead card map on /leads renders styled tiles', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await openLeadsSettled(page);

    // The first card that offers a map — structural pick, no specific lead.
    const openMap = page.getByRole('button', { name: 'Open map' }).first();
    await expect(openMap).toBeVisible({ timeout: 20_000 });
    await openMap.click();

    // The requirement is about the leaflet stylesheet, so its own classes are the right handle.
    const map = page.locator('.leaflet-container').first();
    await expect(map).toBeVisible();
    await expect(map).toHaveCSS('overflow', 'hidden');
    await expect(page.locator('.leaflet-tile-loaded').first()).toBeVisible({ timeout: 20_000 });
    await expect(map.locator('.leaflet-control-zoom')).toBeVisible();
    // Overflow can come from a component's own scss; absolute-positioned panes and controls only exist
    // when leaflet.css itself is in the document, so they prove the carrier delivered it.
    await expect(map.locator('.leaflet-map-pane')).toHaveCSS('position', 'absolute');
    await expect(map.locator('.leaflet-top.leaflet-left')).toHaveCSS('position', 'absolute');
  });
});

test.describe('Requirement: AI search help popover', () => {
  test('Scenario: Help click opens and × closes', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 1440, height: 900 });
    await openLeadsSettled(page);
    await page.getByRole('tab', { name: 'AI Search mode' }).click();

    const help = page.getByRole('button', { name: 'Help' });
    const dialog = page.getByRole('dialog').filter({ hasText: 'How AI search works?' });
    await expect(help).toHaveAttribute('aria-haspopup', 'dialog');

    // Click Help -> dialog opens, expanded, focus moves inside it.
    await help.click();
    await expect(dialog).toBeVisible();
    await expect(help).toHaveAttribute('aria-expanded', 'true');
    await expect
      .poll(() => page.evaluate(() => !!document.activeElement?.closest('[data-testid="hint-popover"]')))
      .toBe(true);

    // × closes it and hands focus back to Help.
    await dialog.getByTestId('hint-popover-close').click();
    await expect(dialog).toHaveCount(0);
    await expect(help).toHaveAttribute('aria-expanded', 'false');
    await expect(help).toBeFocused();

    // Escape closes it too, with the same focus return.
    await help.click();
    await expect(dialog).toBeVisible();
    await page.keyboard.press('Escape');
    await expect(dialog).toHaveCount(0);
    await expect(help).toBeFocused();
  });
});
