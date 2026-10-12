import { test, expect, asRole } from '../fixtures/test.js';
import type { Page } from '@playwright/test';
import { clickChip, excusePreExisting, openMoreFilters } from './search-filters.helpers.js';

/**
 * PENDING — ISTL-7691: URL contract for AutoMatch / My Tickets / QualityHub, ZIP-mode confirm, Status, Rate comment.
 * Runs only under `e2e.sh run search-filters --key ISTL-7691`; /dev-spec-sync promotes it with the delta.
 */

const SUBSCRIPTIONS = /\/subscriptions\/all\?/;
const HUB = /\/leads\/admin\?/;

const waitForList = (page: Page, re: RegExp) => page.waitForResponse((r) => re.test(r.url()));

/** The top-bar State select of the page's own filters panel (the modal has its own copy). */
const topState = (page: Page) =>
  page.locator('app-search-filters istl-select').filter({ hasText: 'State' }).filter({ visible: true }).first();

async function pickState(page: Page, name: string) {
  const select = topState(page);
  await select.locator('.stl-select__head').click();
  await expect(select.locator('.stl-select__body')).toBeVisible();
  await select.locator('.stl-select__search input').fill(name);
  await expect(select.locator('.stl-select-option')).toHaveCount(1);
  await select.locator('.stl-select-option').filter({ hasText: name }).first().click();
  await page.mouse.click(5, 5);
}

/** A selected-filter chip of the card (the `.chip` pill, not the select's own result text). */
const chip = (page: Page, name: string) =>
  page.getByTestId('filter-card').locator('.chip').filter({ hasText: name }).filter({ visible: true }).first();

const topSelect = (page: Page, label: string) =>
  page.locator('app-search-filters istl-select').filter({ hasText: label }).filter({ visible: true }).first();

async function pickIn(page: Page, label: string, option: string) {
  const select = topSelect(page, label);
  await select.locator('.stl-select__head').click();
  await expect(select.locator('.stl-select__body')).toBeVisible();
  const search = select.locator('.stl-select__search input');
  if (await search.count()) {
    await search.fill(option);
    await expect(select.locator('.stl-select-option')).toHaveCount(1);
  }
  await select.locator('.stl-select-option').filter({ hasText: option }).first().click();
  await page.mouse.click(5, 5);
  await expect(select.locator('.stl-select__body')).toHaveCount(0);
}

const useZipsLabel = (page: Page) =>
  page.getByTestId('chip-checkbox-filters-chip-group-0-use_zips').locator('xpath=ancestor::label[1]');

test.describe('Requirement: Credential-gated filters are refused at the URL door', () => {
  test.describe('as a customer', () => {
    test.use(asRole('wholesaler'));
    test('Scenario: A customer deep link does not light the admin filter', async ({ page, allowRuntimeFailure }) => {
      await excusePreExisting(page, allowRuntimeFailure);
      const requests: string[] = [];
      page.on('request', (r) => SUBSCRIPTIONS.test(r.url()) && requests.push(r.url()));
      await page.goto('/auto-match?zips=30301');
      await expect(page.getByTestId('filter-card')).toBeVisible();
      await expect.poll(() => requests.length).toBeGreaterThan(0);
      await expect(page.getByText('30301', { exact: true })).toHaveCount(0);
      for (const url of requests) expect(url).not.toMatch(/[?&]zips=/);
      await expect.poll(() => page.url()).not.toContain('zips=');
    });
  });

  test.describe('as an admin', () => {
    test.use(asRole('admin'));
    test('Scenario: A customer deep link does not light the admin filter', async ({ page, allowRuntimeFailure }) => {
      await excusePreExisting(page, allowRuntimeFailure);
      const first = waitForList(page, SUBSCRIPTIONS);
      await page.goto('/auto-match?zips=30301');
      expect((await first).url()).toContain('zips=30301');
      await expect(chip(page, '30301')).toBeVisible();
    });
  });
});

test.describe('Requirement: AutoMatch, My Tickets and QualityHub write their filters to the URL', () => {
  test.use(asRole('admin'));

  test('Scenario: Picking a State on AutoMatch writes the URL', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.goto('/auto-match');
    await expect(topState(page)).toBeVisible();
    const requests: string[] = [];
    page.on('request', (r) => SUBSCRIPTIONS.test(r.url()) && requests.push(r.url()));
    await pickState(page, 'Georgia');
    await expect(page).toHaveURL(/[?&]state=GA\b/);
    expect(new URL(page.url()).searchParams.get('page')).toBe('1');
    await expect(chip(page, 'Georgia')).toBeVisible();
    await expect.poll(() => requests.filter((u) => /[?&]states=GA\b/.test(u)).length).toBe(1);
    await chip(page, 'Georgia').getByRole('button', { name: 'Remove' }).click();
    await expect.poll(() => page.url()).not.toContain('state=');
  });

  test('Scenario: A reload restores the applied filters', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    const first = waitForList(page, SUBSCRIPTIONS);
    await page.goto('/auto-match?page=1&state=GA');
    expect((await first).url()).toMatch(/[?&]states=GA\b/);
    await expect(chip(page, 'Georgia')).toBeVisible();
    await expect(topState(page)).toContainText('Georgia');
    await page.reload();
    await expect(chip(page, 'Georgia')).toBeVisible();
    await expect(topState(page)).toContainText('Georgia');
  });
  test('Scenario: My Tickets and QualityHub write too', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.goto('/issues');
    await expect(topSelect(page, 'Status')).toBeVisible();
    await pickIn(page, 'Status', 'New');
    const searchBox = page.locator('input[type="search"]').filter({ visible: true }).first();
    await searchBox.fill('refund');
    await searchBox.press('Enter');
    await expect(page).toHaveURL(/[?&]status=new\b/);
    await expect(page).toHaveURL(/[?&]search=refund\b/);
    await page.reload();
    await expect(page.getByTestId('filter-card').getByText('Search: refund')).toBeVisible();
    await expect(topSelect(page, 'Status')).toContainText('New');

    await page.goto('/lead-hub');
    await expect(topSelect(page, 'State')).toBeVisible();
    await pickIn(page, 'State', 'Georgia');
    await expect(page).toHaveURL(/[?&]state=GA\b/);
    await page.reload();
    await expect(chip(page, 'Georgia')).toBeVisible();
  });

  test.describe('on My leads', () => {
    test.use(asRole('wholesaler'));
    test('Scenario: My leads still owns its URL', async ({ page, allowRuntimeFailure }) => {
      await excusePreExisting(page, allowRuntimeFailure);
      await page.goto('/my-leads');
      await openMoreFilters(page);
      await clickChip(page, 0);
      await page.getByTestId('filters-more-apply').click();
      await expect(page.getByTestId('filter-card')).toBeVisible();
      await page.waitForTimeout(1500);
      // the page serializes its own query (page, lead_details[...]); the panel adds no key of its own
      const keys = [...new URL(page.url()).searchParams.keys()];
      expect(keys.length).toBeGreaterThan(0);
      for (const key of keys) expect(key).toMatch(/^(page|lead_details\[.+\])$/);
    });
  });
});

test.describe('Requirement: The panel follows the URL when the browser navigates', () => {
  test.describe('on AutoMatch', () => {
    test.use(asRole('admin'));
    test('Scenario: Browser Back on AutoMatch', async ({ page, allowRuntimeFailure }) => {
      await excusePreExisting(page, allowRuntimeFailure);
      await page.goto('/auto-match');
      await expect(topSelect(page, 'State')).toBeVisible();
      await pickIn(page, 'State', 'Georgia');
      await expect(page).toHaveURL(/state=GA\b/);
      await pickIn(page, 'State', 'Alabama');
      await expect(page).toHaveURL(/state=[^&]*AL\b/);
      const historyLength = await page.evaluate(() => history.length);

      const requests: string[] = [];
      page.on('request', (r) => SUBSCRIPTIONS.test(r.url()) && requests.push(r.url()));
      await page.goBack();
      await expect.poll(() => requests.length).toBeGreaterThan(0);
      await expect(page).toHaveURL(/state=GA\b/);
      await expect(page.getByTestId('filter-card').locator('.chip').filter({ hasText: 'Alabama' })).toHaveCount(0);
      await expect(chip(page, 'Georgia')).toBeVisible();
      await page.waitForTimeout(800);
      expect(requests.filter((u) => /[?&]states=GA\b/.test(u) && !/AL/.test(u)).length).toBe(1);
      expect(await page.evaluate(() => history.length)).toBe(historyLength);

      await page.goForward();
      await expect(page).toHaveURL(/state=[^&]*AL\b/);
      await expect(chip(page, 'Alabama')).toBeVisible();
      expect(await page.evaluate(() => history.length)).toBe(historyLength);
    });
  });

  test.describe('on the lead feed', () => {
    test.use(asRole('wholesaler'));
    test('Scenario: Browser Back on the lead feed', async ({ page, allowRuntimeFailure }) => {
      await excusePreExisting(page, allowRuntimeFailure);
      await page.goto('/leads');
      await expect(topSelect(page, 'State')).toBeVisible();
      await pickIn(page, 'State', 'Alabama');
      await expect(page).toHaveURL(/state=[^&]*AL\b/);
      await pickIn(page, 'State', 'Alaska');
      await expect(page).toHaveURL(/state=[^&]*AK\b/);
      await page.goBack();
      await expect(chip(page, 'Alabama')).toBeVisible();
      await expect(page.getByTestId('filter-card').locator('.chip').filter({ hasText: 'Alaska' })).toHaveCount(0);
    });
  });
});

test.describe('Requirement: Switching ZIP mode on AutoMatch asks for confirmation', () => {
  test.use(asRole('admin'));

  test('Scenario: Admin round trip with Cancel and confirm', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/auto-match');
    await openMoreFilters(page);
    const state = page.getByTestId('filters-field-state');
    await state.locator('.stl-select__head').click();
    await state.locator('.stl-select__search input').fill('Georgia');
    await expect(state.locator('.stl-select-option')).toHaveCount(1);
    await state.locator('.stl-select-option').filter({ hasText: 'Georgia' }).first().click();

    // ON: Cancel keeps the draft
    await useZipsLabel(page).click();
    const dialog = page.locator('mat-dialog-container');
    await expect(dialog).toContainText('Switch to ZIP codes?');
    await expect(dialog).toContainText(
      'Your selected states and counties will be kept and come back when you switch to States.',
    );
    await dialog.getByRole('button', { name: 'Cancel' }).click();
    await expect(dialog).toHaveCount(0);
    await expect(page.getByTestId('filters-field-state')).toBeVisible();
    await expect(page.getByTestId('chip-checkbox-filters-chip-group-0-use_zips')).not.toBeChecked();

    // ON: confirm switches to the ZIP input
    await useZipsLabel(page).click();
    await page.locator('mat-dialog-container').getByRole('button', { name: 'Switch to ZIPs' }).click();
    await expect(page.locator('.istl-chip-input__input').filter({ visible: true })).toBeVisible();
    await expect(page.getByTestId('filters-field-state')).toHaveCount(0);

    // OFF with a ZIP typed: the other dialog, Cancel keeps ZIP mode
    const zips = page.locator('.istl-chip-input__input').filter({ visible: true });
    await zips.fill('30301');
    await zips.press('Enter');
    await useZipsLabel(page).click();
    await expect(page.locator('mat-dialog-container')).toContainText('Switch back to States?');
    await expect(page.locator('mat-dialog-container')).toContainText('Your entered ZIP codes will be cleared.');
    await page.locator('mat-dialog-container').getByRole('button', { name: 'Cancel' }).click();
    await expect(page.locator('.istl-chip-input__input').filter({ visible: true })).toBeVisible();
    await useZipsLabel(page).click();
    await page.locator('mat-dialog-container').getByRole('button', { name: 'Switch to States' }).click();
    await expect(page.getByTestId('filters-field-state')).toBeVisible();
  });
});

test.describe('Requirement: AutoMatch Status is offered in All filters at every width', () => {
  test.use(asRole('admin'));

  test('Scenario: Status under County at 1440', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/auto-match');
    await openMoreFilters(page);
    const state = page.getByTestId('filters-field-state');
    await state.locator('.stl-select__head').click();
    await state.locator('.stl-select__search input').fill('Georgia');
    await expect(state.locator('.stl-select-option')).toHaveCount(1);
    await state.locator('.stl-select-option').filter({ hasText: 'Georgia' }).first().click();
    await expect(page.getByTestId('filters-field-county_slugs')).toBeVisible();
    const left = await page.evaluate(() =>
      [...document.querySelectorAll('[data-testid^="filters-field-"]')]
        .map((e) => (e as HTMLElement).dataset.testid!)
        .filter((id) => ['use_zips', 'state', 'county_slugs', 'activity'].some((k) => id === `filters-field-${k}`)),
    );
    expect(left).toEqual([
      'filters-field-use_zips',
      'filters-field-state',
      'filters-field-county_slugs',
      'filters-field-activity',
    ]);
  });
});

test.describe('Requirement: My Tickets offers no Rate comment filter', () => {
  test.use(asRole('admin'));

  test('Scenario: Support modal without Rate comment', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/issues');
    await openMoreFilters(page);
    const ids = await page.evaluate(() =>
      [...document.querySelectorAll('[data-testid^="filters-field-"]')].map((e) => (e as HTMLElement).dataset.testid!),
    );
    expect(ids).toEqual([
      'filters-field-entity_name',
      'filters-field-unread',
      'filters-field-status',
      'filters-field-autorefund_decision',
      'filters-field-tags',
    ]);
    await expect(page.getByTestId('filters-field-user_comment')).toHaveCount(0);
    await expect(page.getByText('Rate comment')).toHaveCount(0);
  });
});

test.describe('Requirement: State is the canonical deep-link key on every host', () => {
  test.use(asRole('admin'));

  test('Scenario: QualityHub state deep link filters', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    const first = waitForList(page, HUB);
    await page.goto('/lead-hub?state=GA');
    expect((await first).url()).toMatch(/[?&]state=GA\b/);
    await expect(chip(page, 'Georgia')).toBeVisible();
    await expect(topSelect(page, 'State')).toContainText('Georgia');
  });

  test('Scenario: A states deep link is ignored on both hosts', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    for (const [route, list] of [
      ['/auto-match', SUBSCRIPTIONS],
      ['/lead-hub', HUB],
    ] as const) {
      const first = waitForList(page, list);
      await page.goto(`${route}?states=GA`);
      expect((await first).url()).not.toMatch(/[?&]states?=/);
      await expect(page.getByTestId('filter-card').locator('.chip').filter({ hasText: 'Georgia' })).toHaveCount(0);
      await expect.poll(() => new URL(page.url()).searchParams.has('states')).toBe(false);
    }
  });
});

test.describe('Requirement: ZIP mode is a draft-level switch that replaces State and County', () => {
  test.use(asRole('admin'));

  test('Scenario: QA path — State and County survive a ZIP round trip', async ({ page, allowRuntimeFailure }) => {
    await excusePreExisting(page, allowRuntimeFailure);
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/auto-match');
    await openMoreFilters(page);
    const state = page.getByTestId('filters-field-state');
    await state.locator('.stl-select__head').click();
    await state.locator('.stl-select__search input').fill('Georgia');
    await expect(state.locator('.stl-select-option')).toHaveCount(1);
    await state.locator('.stl-select-option').filter({ hasText: 'Georgia' }).first().click();
    const county = page.getByTestId('filters-field-county_slugs');
    await expect(county).toBeVisible();
    await county.locator('.stl-select__head').click();
    await expect(county.locator('.stl-select-option').first()).toBeVisible();
    await county.locator('.stl-select-option').first().click();
    await page.locator('.filters-more__body').click({ position: { x: 4, y: 4 } });
    await expect(county.locator('.stl-select__body')).toHaveCount(0);

    await useZipsLabel(page).click();
    await page.locator('mat-dialog-container').getByRole('button', { name: 'Switch to ZIPs' }).click();
    await expect(page.getByTestId('filters-field-state')).toHaveCount(0);
    await useZipsLabel(page).click();
    // nothing typed in the ZIP input, so switching back asks nothing
    if (await page.locator('mat-dialog-container').count()) {
      await page.locator('mat-dialog-container').getByRole('button', { name: 'Switch to States' }).click();
    }
    await expect(page.getByTestId('filters-field-state')).toBeVisible();

    const request = page.waitForRequest((r) => SUBSCRIPTIONS.test(r.url()) && /[?&]states=GA\b/.test(r.url()));
    await page.getByTestId('filters-more-apply').click();
    const url = new URL((await request).url());
    expect(url.searchParams.get('county')).toBeTruthy();
    expect(url.searchParams.get('zips')).toBeNull();
    await expect(chip(page, 'Georgia')).toBeVisible();
    await expect(page).toHaveURL(/[?&]state=GA\b/);
    await expect(page).toHaveURL(/[?&]county_slugs=[^&]+/);
    expect(new URL(page.url()).searchParams.get('zips')).toBeNull();
  });
});
