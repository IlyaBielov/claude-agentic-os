import { test, expect, asRole } from '../fixtures/test.js';
import type { Route } from '@playwright/test';

/**
 * Capability: admin-settings-balance-packages  ->  .claude/specs/admin-settings-balance-packages/spec.md
 *
 * Every `test()` title is a Requirement or Scenario name from that living spec, verbatim.
 * That is the link between prose truth and executable truth: rename one, `/dev-e2e heal`
 * notices the other.
 *
 * Data discipline: this page writes to the SHARED stl-dev database, so this suite asserts a
 * CLIENT-SIDE guard and never a stored value. The two settings it types into are read by the
 * whole team; the contract under test is precisely that an invalid pair never leaves the browser.
 */

test.use(asRole('admin'));

/** POST /settings (create) and PATCH /settings/{id} (update) — the only two write paths. */
const SETTINGS_WRITE = /\/settings(\/[^/?]+)?(\?|$)/;

test.describe('Requirement: Expiration notification period validation', () => {
  test('Scenario: Save dialog names the period field', async ({ page, allowRuntimeFailure }) => {
    // HubSpot's tracker, pulled in on every authenticated page. Not this app, and Chrome's ORB
    // blocks it anyway — the same allowance the search-filters suite makes.
    allowRuntimeFailure(/hs-scripts\.com/, 'third-party HubSpot tracker, blocked by Chrome ORB');

    // Safety net, not part of the assertion: the contract is that the save is blocked in the
    // browser, so nothing should ever reach the backend. If that guard ever regressed, an
    // unintercepted run would persist a 5-day burnout window on shared dev for the whole team.
    // Recording the attempts also turns "was it really blocked?" into a hard assertion below.
    const writeAttempts: string[] = [];
    await page.route(SETTINGS_WRITE, async (route: Route) => {
      const method = route.request().method();
      if (method === 'POST' || method === 'PATCH') {
        writeAttempts.push(`${method} ${route.request().url()}`);
        await route.abort('aborted');
        return;
      }
      await route.continue();
    });

    // `/settings`, not `/admin/settings`: the component lives under pages/admin/, but the route is
    // a child of the empty-path MainComponent shell (main-routing.module.ts) — the same path the
    // app's own sidebar links to.
    await page.goto('/settings');
    await page.getByRole('button', { name: 'Balance packages settings' }).click();

    const burnoutWindow = page.getByRole('spinbutton', { name: 'Bonuses burn out' });
    const period = page.getByRole('spinbutton', { name: /Expiration notification period/ });
    await expect(burnoutWindow).toBeVisible();
    await expect(period).toBeVisible();

    // A period wider than the window it is bounded by: 7 days of warning about a balance that
    // only lives for 5.
    await burnoutWindow.fill('5');
    await period.fill('7');
    await period.blur();

    await page.getByRole('button', { name: 'Save' }).click();

    // The dialog is built from the slug, humanized, plus the group validator's own message —
    // so this pins both that the right FIELD is named and that the window value is quoted back.
    const dialog = page.getByRole('dialog');
    await expect(dialog).toContainText('Please fix the following field before saving:');
    await expect(dialog).toContainText('Burnout Balance Bonus Reminder Days');
    await expect(dialog).toContainText('must be shorter than the burnout window (5 days)');

    expect(
      writeAttempts,
      'the save must be blocked client-side — nothing may reach /settings'
    ).toEqual([]);
  });
});
