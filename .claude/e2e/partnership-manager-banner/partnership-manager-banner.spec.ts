import { test, expect, asRole } from '../fixtures/test.js';

/**
 * Capability: partnership-manager-banner  →  .claude/specs/partnership-manager-banner/spec.md
 *
 * Every `test()` title is a Requirement or Scenario name from that spec, verbatim. Only the
 * fixture-free half is authored here: no ilya-* account is guaranteed to own a provider record, so
 * the admin create-form branch of `/provider` is the durable proxy for the banner not being on the
 * provider page at all. The owning-account half of the scenario — the Webhook URL row being the
 * first element of the form fields — needs a provider-owning account and stays hand-driven.
 */

test.describe('Partnership manager banner placement', () => {
  test.use(asRole('admin'));

  test('No longer shown on the provider page', async ({ page, allowRuntimeFailure }) => {
    // Unrelated third-party HubSpot chat script, blocked by Chrome's opaque-response-blocking on
    // this page regardless of this feature — not something the provider page controls.
    allowRuntimeFailure(/ERR_BLOCKED_BY_ORB.*hs-scripts\.com/, 'HubSpot widget script blocked by ORB, unrelated to this page');

    await page.goto('/provider');

    // Confirm the create-form branch actually loaded (empty Name field, no Webhook URL row) —
    // otherwise an absent testid could just mean the page redirected somewhere else.
    await expect(page.getByRole('textbox', { name: /^Name/ })).toBeVisible();
    await expect(page.getByText(/Webhook URL/i)).not.toBeVisible();

    await expect(page.getByTestId('partnership-manager-banner')).not.toBeVisible();
    // Regression guard for the deleted component this ticket replaced.
    await expect(page.getByTestId('provider-manager-contact')).not.toBeVisible();
  });
});
