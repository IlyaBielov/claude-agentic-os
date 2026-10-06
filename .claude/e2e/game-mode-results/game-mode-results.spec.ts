import { test, expect, asRole } from '../fixtures/test.js';
import type { Page } from '@playwright/test';

/**
 * Capability: game-mode-results  ->  .claude/specs/game-mode-results/spec.md
 *
 * Every `test()` title is a Requirement or Scenario name from that living spec, verbatim.
 * That is the link between prose truth and executable truth: rename one, `/dev-e2e heal`
 * notices the other.
 *
 * Data discipline: the local monorepo `lead-service` is down, so BOTH
 * `/lead/game-mode/results` and `/lead/game-mode/attempts` are route-mocked here — the suite
 * never depends on shared stl-dev data or on a real multi-attempt lead (dev has none: every
 * (user, lead) pair has exactly one recorded attempt today).
 *
 * The remaining `verify` scenarios for this requirement/spec area stay `manual`: "Legacy lead
 * on dev" rides the real absent-attempts leads, and the two layout scenarios are Figma-fidelity
 * judgment calls — neither belongs in a structural, data-agnostic suite like this one.
 */

test.use(asRole('wholesaler'));

const RESULTS_PATTERN = '**/api/v2/lead/game-mode/results*';
const ATTEMPTS_PATTERN = '**/api/v2/lead/game-mode/attempts*';

/** Pre-existing, unrelated monorepo-gateway fault present on every game-mode load. */
const CART_SUMMARY = /\/api\/v2\/cart\/summary/;
/** Third-party/static assets this page pulls in — not this app, unrelated to game-mode-results. */
const THIRD_PARTY_ASSETS = /(hs-scripts\.com|speed-to-lead-test\.s3\.amazonaws\.com|favicon-test\.png)/;

/** The one lead the mocked `/results` payload scores — matches `game-mode.fixtures.ts`. */
const AGENT_ID = 'doug-kowalski';

const RESULTS_PAYLOAD = [
  {
    _id: 'res_1',
    user: 'ilya-wholesaler',
    user_phone: null,
    agent_id: AGENT_ID,
    agent_phone: '+1 (220) 220-5843',
    results: {
      overallScore: 8.8,
      categoryScores: {
        lead_motivation_qualification: 9,
        rapport_trust_building: 9,
        pricing_strategy_negotiation: 8,
        conversation_management_listening: 9,
        property_market_analysis: 8,
        closing_next_steps: 9,
        solution_deal_structuring: 8,
        compliance: 10,
      },
      scenarioEvaluation: { targetSkillsAddressed: ['Rapport', 'Discovery'], missed: [] },
      summary: { overallAssessment: 'Strong call overall, great rapport and closing.' },
      actionableInsights: [{ text: 'Keep leading with empathy.' }],
      analyzedAt: '2026-09-01T10:00:00.000Z',
      metadata: { retellDurationMs: 240_000, retellDirection: 'outbound' },
    },
    bonus_credited: false,
    bonus_amount: null,
    date_created: 100,
    date_updated: 100,
  },
];

const ATTEMPTS_PAYLOAD = {
  items: [
    {
      _id: 'att_1',
      callRecordId: 'call_1',
      agent_id: AGENT_ID,
      score: 8.8,
      is_best: true,
      date_created: 100,
      results: {
        overallScore: 8.8,
        categoryScores: {
          lead_motivation_qualification: 9,
          rapport_trust_building: 9,
          pricing_strategy_negotiation: 8,
          conversation_management_listening: 9,
          property_market_analysis: 8,
          closing_next_steps: 9,
          solution_deal_structuring: 8,
          compliance: 10,
        },
        scenarioEvaluation: { targetSkillsAddressed: ['Rapport', 'Discovery'], missed: [] },
        summary: { overallAssessment: 'Strong call overall, great rapport and closing.' },
        actionableInsights: [{ text: 'Keep leading with empathy.' }],
        analyzedAt: '2026-09-01T10:00:00.000Z',
        metadata: { retellDurationMs: 240_000, retellDirection: 'outbound' },
      },
    },
    {
      _id: 'att_2',
      callRecordId: 'call_2',
      agent_id: AGENT_ID,
      score: 7.4,
      is_best: false,
      date_created: 200,
      results: {
        overallScore: 7.4,
        categoryScores: {
          lead_motivation_qualification: 7,
          rapport_trust_building: 7,
          pricing_strategy_negotiation: 6,
          conversation_management_listening: 8,
          property_market_analysis: 7,
          closing_next_steps: 8,
          solution_deal_structuring: 7,
          compliance: 9,
        },
        scenarioEvaluation: {
          targetSkillsAddressed: ['Discovery'],
          missed: ['Pricing objection handling'],
        },
        summary: { overallAssessment: 'Gaps in objection handling but decent rapport.' },
        actionableInsights: [{ text: 'Practice pricing pushback responses.' }],
        analyzedAt: '2026-09-02T10:00:00.000Z',
        metadata: { retellDurationMs: 180_000, retellDirection: 'outbound' },
      },
    },
  ],
  best_call_record_id: 'call_1',
  totalDocs: 2,
  page: 1,
  limit: 100,
  totalPages: 1,
  hasNextPage: false,
};

/** The exact copy the requirement pins — a partial-string assert would let this drift. */
const TOOLTIP_COPY =
  'This is your best score so far. Every call you make is analyzed — pick a specific attempt below to see its score and feedback.';

/**
 * Puts the account into Game Mode via the UI if it is not already there. Idempotent: a
 * previously-interrupted run (e.g. a prior mutation-test crash) can leave the account mid-mode,
 * so this checks the real state rather than assuming a clean slate.
 */
async function ensureInGameMode(page: Page): Promise<void> {
  await page.goto('/game-mode/my-crm');

  // The route guard's redirect (if any) is a client-side (Angular) navigation that happens
  // AFTER page.goto()'s own promise resolves AND after the guard's own async check — so both
  // `page.url()` and a URL-based wait race it: the URL still reads '/game-mode/my-crm' for a
  // moment even when we are about to be bounced out. Wait for a UI landmark instead, which can
  // only appear once the guard has actually decided.
  const enterBanner = page.getByTestId('enter-game-mode-banner-topbar');
  const myCrmHeading = page.getByRole('heading', { name: 'MyCRM', exact: true });
  await Promise.race([
    enterBanner.waitFor({ state: 'visible', timeout: 15_000 }),
    myCrmHeading.waitFor({ state: 'visible', timeout: 15_000 }),
  ]);

  if (await myCrmHeading.isVisible().catch(() => false)) {
    return;
  }

  await enterBanner.click();
  // `enterGameMode()` POSTs, then client-side navigates to '/game-mode' on success.
  await page.waitForURL('**/game-mode');

  // From here, navigate the REST of the way via the sidebar's own link (a client-side
  // routerLink the sidebar rewrites to '/game-mode/my-crm' while in Game Mode) rather than a
  // second `page.goto()` — a hard reload this soon after `enter()` races the just-completed
  // server-side effect and can bounce the guard back out before the session settles.
  await page.locator('a[href="/game-mode/my-crm"]').first().click();
  await myCrmHeading.waitFor({ state: 'visible', timeout: 15_000 });
}

/**
 * Leaves Game Mode via the UI so the shared dev account is found off again, exactly as before
 * this suite ran. Called from `afterEach`, which Playwright always runs — including after a
 * failed test — so this must not assume any particular UI state (drawer open or not).
 */
async function turnOffGameMode(page: Page): Promise<void> {
  const closeDrawer = page.getByRole('button', { name: 'Back to demo leads' });
  if (await closeDrawer.isVisible().catch(() => false)) {
    await closeDrawer.click().catch(() => undefined);
  }
  const toggle = page.getByRole('button', { name: /Turn off Game Mode/i });
  if (await toggle.isVisible().catch(() => false)) {
    await toggle.click().catch(() => undefined);
  }
}

/** Opens the CloserCoach drawer on the one lead the mocked `/results` payload scores. */
async function openDougKowalskiResults(page: Page): Promise<void> {
  const row = page.getByRole('row', { name: /Doug Kowalski/i });
  await row.getByRole('button', { name: 'View results' }).click();
  await expect(page.getByTestId('best-score-info')).toBeVisible();
}

/**
 * Presses real `Tab` (not `.focus()` — a programmatic focus reports the UA's default ring, not
 * this app's `:focus-visible` styling, and would false-negative the a11y assertions) until the
 * given `data-testid` is the focused element, bounded so a broken tab order fails loudly instead
 * of hanging. The exact press count is not the contract — the page's own DOM order is — so this
 * walks it rather than hard-coding a number.
 */
async function tabUntilTestId(page: Page, testId: string, max = 40): Promise<void> {
  for (let i = 0; i < max; i++) {
    await page.keyboard.press('Tab');
    const current = await page.evaluate(() => document.activeElement?.getAttribute('data-testid') ?? null);
    if (current === testId) {
      return;
    }
  }
  throw new Error(`Tab traversal did not reach [data-testid="${testId}"] within ${max} presses`);
}

/**
 * The tooltip a given trigger is wired to. The strip carries two ⓘ triggers (best score and the
 * switcher's help), so `getByRole('tooltip')` matches two CDK describer nodes and is no longer
 * unique — resolve through the trigger's own `aria-describedby` instead.
 */
async function tooltipFor(page: Page, testId: string) {
  const id = await page.getByTestId(testId).getAttribute('aria-describedby');
  expect(id, `[data-testid="${testId}"] must be wired to a tooltip via aria-describedby`).toBeTruthy();
  return page.locator(`#${id}`);
}

test.beforeEach(async ({ page, allowRuntimeFailure }) => {
  allowRuntimeFailure(CART_SUMMARY, 'pre-existing 502 from the monorepo gateway — unrelated to game-mode-results');
  allowRuntimeFailure(THIRD_PARTY_ASSETS, 'third-party/static assets unrelated to game-mode-results');

  await page.route(RESULTS_PATTERN, (route) => route.fulfill({ json: RESULTS_PAYLOAD }));
  await page.route(ATTEMPTS_PATTERN, (route) => route.fulfill({ json: ATTEMPTS_PAYLOAD }));

  await ensureInGameMode(page);
  await openDougKowalskiResults(page);
});

test.afterEach(async ({ page }) => {
  await turnOffGameMode(page);
});

test.describe('Requirement: Best-score tooltip explains the best-score logic', () => {
  test('Scenario: Tooltip copy on hover', async ({ page }) => {
    await page.getByTestId('best-score-info').hover();

    await expect(await tooltipFor(page, 'best-score-info')).toHaveText(TOOLTIP_COPY);
  });

  test('Scenario: Tooltip is reachable by keyboard', async ({ page }) => {
    await tabUntilTestId(page, 'best-score-info');

    const infoButton = page.getByTestId('best-score-info');
    await expect(infoButton).toBeFocused();

    // A real Tab must leave a VISIBLE ring — this is what el.focus() cannot certify.
    const outlineStyle = await infoButton.evaluate((el) => getComputedStyle(el).outlineStyle);
    expect(outlineStyle, 'focus ring must be visible after a real Tab').not.toBe('none');

    await expect(await tooltipFor(page, 'best-score-info')).toHaveText(TOOLTIP_COPY);
  });
});

test.describe('Requirement: Attempt tabs are keyboard operable and accessible', () => {
  test('Scenario: Keyboard switch in the running app', async ({ page }) => {
    // Walks past the strip's help ⓘ to the selected tab — roving tabindex means the selected
    // tab is the only one in the tab order, so the first `attempt-tab` reached is Try 1.
    await tabUntilTestId(page, 'attempt-tab');
    await page.keyboard.press('ArrowRight'); // ARIA Tabs: arrow moves focus + selection to Try 2

    const try2Tab = page.getByRole('tab', { name: /Try 2/ });
    await expect(try2Tab).toBeFocused();

    const outlineStyle = await try2Tab.evaluate((el) => getComputedStyle(el).outlineStyle);
    expect(outlineStyle, 'focus ring must be visible on the active tab').not.toBe('none');

    await page.keyboard.press('Enter');

    // Then: the ring, summary and header badges switch to Try 2's own payload...
    await expect(page.locator('.closer-coach__ring-number')).toHaveText('74');
    await expect(page.locator('.closer-coach__summary')).toHaveText(
      'Gaps in objection handling but decent rapport.',
    );
    await expect(page.getByTestId('attempt-try-badge')).toHaveText('Try 2');
    await expect(page.getByTestId('best-attempt-badge')).toHaveCount(0);

    // ...and `aria-selected` moves with it.
    await expect(try2Tab).toHaveAttribute('aria-selected', 'true');
    await expect(page.getByRole('tab', { name: /Try 1/ })).toHaveAttribute('aria-selected', 'false');
  });
});

test.describe('Requirement: Non-best attempt explains why the best score still stands', () => {
  test('Scenario: The banner is announced and does not reserve space when absent', async ({ page }) => {
    // Default beforeEach mock (ATTEMPTS_PAYLOAD): Try 1 (att_1) is best at 88, Try 2 (att_2) is
    // non-best at 74 — the drawer opens with Try 1 (best) already selected, so no extra
    // navigation is needed to reach the "best selected, no banner" starting state.
    const stripToBreakdownGap = async (): Promise<number> => {
      const stripBox = await page.locator('.attempt-tabs').boundingBox();
      const breakdownBox = await page.locator('.closer-coach__breakdown').boundingBox();
      if (!stripBox || !breakdownBox) {
        throw new Error('strip or breakdown not found in the DOM');
      }
      return breakdownBox.y - (stripBox.y + stripBox.height);
    };

    await expect(page.getByTestId('attempt-not-best-notice')).toHaveCount(0);
    const bestStateGap = await stripToBreakdownGap();

    await page.getByRole('tab', { name: /Try 2/ }).click();
    const notice = page.getByTestId('attempt-not-best-notice');
    await expect(notice).toBeVisible();
    await expect(notice).toHaveAttribute('role', 'status');
    await expect(notice).toContainText('Scored 74');
    await expect(notice).toContainText('your best is still 88');

    await page.getByRole('tab', { name: /Try 1/ }).click();
    await expect(notice).toHaveCount(0);

    // The point of the scenario: no phantom gap left behind by the notice having ever mounted.
    // `.closer-coach__panel` is a flex column with its own `gap`, so an always-present (even if
    // empty) wrapper would inflate this measurement — allow 1px of layout rounding, nothing more.
    const bestStateGapAfter = await stripToBreakdownGap();
    expect(bestStateGapAfter).toBeLessThanOrEqual(bestStateGap + 1);
  });
});

test.describe('Requirement: The attempts strip offers Load more only when more attempts exist', () => {
  test('Scenario: Keyboard path in the running app', async ({ page }) => {
    const PAGE_1 = {
      items: [ATTEMPTS_PAYLOAD.items[0], ATTEMPTS_PAYLOAD.items[1]],
      best_call_record_id: 'call_1',
      totalDocs: 3,
      page: 1,
      limit: 100,
      totalPages: 2,
      hasNextPage: true,
    };
    const PAGE_2_ITEM = {
      _id: 'att_3',
      callRecordId: 'call_3',
      agent_id: AGENT_ID,
      score: 6.1,
      is_best: false,
      date_created: 300,
      results: {
        overallScore: 6.1,
        categoryScores: {
          lead_motivation_qualification: 6,
          rapport_trust_building: 6,
          pricing_strategy_negotiation: 5,
          conversation_management_listening: 6,
          property_market_analysis: 6,
          closing_next_steps: 6,
          solution_deal_structuring: 6,
          compliance: 7,
        },
        scenarioEvaluation: { targetSkillsAddressed: [], missed: ['Discovery'] },
        summary: { overallAssessment: 'Struggled to build rapport early.' },
        actionableInsights: [{ text: 'Open with a warmer intro.' }],
        analyzedAt: '2026-09-03T10:00:00.000Z',
        metadata: { retellDurationMs: 150_000, retellDirection: 'outbound' },
      },
    };
    const PAGE_2 = {
      items: [PAGE_2_ITEM],
      best_call_record_id: 'call_1',
      totalDocs: 3,
      page: 2,
      limit: 100,
      totalPages: 2,
      hasNextPage: false,
    };

    // Overrides the beforeEach's ATTEMPTS_PATTERN route (last-registered wins) — reading the
    // request's own `page` param rather than call-ordering keeps this robust to a retry.
    await page.route(ATTEMPTS_PATTERN, async (route) => {
      const requestUrl = new URL(route.request().url());
      const pageParam = requestUrl.searchParams.get('page');
      await route.fulfill({ json: pageParam === '2' ? PAGE_2 : PAGE_1 });
    });

    // A hard reload (not a second `openDougKowalskiResults`) so the store re-fetches page 1
    // against the two-page mock instead of reusing whatever the beforeEach's default mock
    // already loaded into memory.
    await page.reload();
    await openDougKowalskiResults(page);

    const loadMore = page.getByTestId('attempts-load-more');
    await expect(loadMore).toHaveAccessibleName(/Load more.*1 remaining/);

    // Structural contract: sibling of the tablist, not a tab itself.
    await expect(loadMore).not.toHaveAttribute('role', 'tab');
    const tablist = page.getByRole('tablist');
    await expect(tablist.getByTestId('attempts-load-more')).toHaveCount(0);

    await tabUntilTestId(page, 'attempts-load-more');
    await expect(loadMore).toBeFocused();
    const outlineStyle = await loadMore.evaluate((el) => getComputedStyle(el).outlineStyle);
    expect(outlineStyle, 'focus ring must be visible on Load more').not.toBe('none');

    await page.keyboard.press('Enter');

    await expect(page.getByRole('tab', { name: /Try 3/ })).toBeVisible();
    // Numbering of the already-present tabs must not change.
    await expect(page.getByRole('tab', { name: /Try 1/ })).toBeVisible();
    await expect(page.getByRole('tab', { name: /Try 2/ })).toBeVisible();
    await expect(page.getByTestId('attempts-load-more')).toHaveCount(0);

    // Focus stays inside the strip, never falls back to document.body.
    const activeIsBody = await page.evaluate(() => document.activeElement === document.body);
    expect(activeIsBody, 'focus must not fall back to document.body after exhaustion').toBe(false);
    const activeInStrip = await page.evaluate(
      () => document.activeElement?.closest('.attempt-tabs') !== null
    );
    expect(activeInStrip, 'focus must remain inside the attempts strip').toBe(true);
  });
});

test.describe('Requirement: Attempts strip matches the design intent', () => {
  test('Scenario: Ten attempts wrap instead of overflowing', async ({ page }) => {
    const TEN_ITEMS = Array.from({ length: 10 }, (_, i) => ({
      _id: `att_${i + 1}`,
      callRecordId: `call_${i + 1}`,
      agent_id: AGENT_ID,
      score: 7 + (i % 3) * 0.5,
      is_best: i === 0,
      date_created: 100 * (i + 1),
      results: {
        overallScore: 7 + (i % 3) * 0.5,
        categoryScores: {
          lead_motivation_qualification: 7,
          rapport_trust_building: 7,
          pricing_strategy_negotiation: 7,
          conversation_management_listening: 7,
          property_market_analysis: 7,
          closing_next_steps: 7,
          solution_deal_structuring: 7,
          compliance: 7,
        },
        scenarioEvaluation: { targetSkillsAddressed: [], missed: [] },
        summary: { overallAssessment: `Attempt ${i + 1} summary.` },
        actionableInsights: [{ text: 'Keep practicing.' }],
        analyzedAt: '2026-09-01T10:00:00.000Z',
        metadata: { retellDurationMs: 200_000, retellDirection: 'outbound' },
      },
    }));
    const TEN_ATTEMPTS_PAYLOAD = {
      items: TEN_ITEMS,
      best_call_record_id: 'call_1',
      totalDocs: 10,
      page: 1,
      limit: 100,
      totalPages: 1,
      hasNextPage: false,
    };

    await page.route(ATTEMPTS_PATTERN, (route) => route.fulfill({ json: TEN_ATTEMPTS_PAYLOAD }));
    await page.reload();
    await openDougKowalskiResults(page);

    // The requirement's own boundary is >=1200px, not the suite's default 1920x1080 — at 1920px
    // the switcher column has enough room to fit all 10 tabs in a single row regardless of
    // `flex-wrap` (proved by a mutation test: flex-wrap: nowrap stayed green at 1920px). Resized
    // AFTER the drawer is open — the narrower width breaks the responsive top nav used by
    // ensureInGameMode/openDougKowalskiResults if applied before navigation.
    await page.setViewportSize({ width: 1280, height: 900 });

    const tabs = page.getByRole('tab');
    await expect(tabs).toHaveCount(10);

    // `.attempt-tabs` is the strip's own card (`attempt-tabs.component.html`'s root element) —
    // the containment boundary the requirement means by "inside the card": when the tab row
    // doesn't wrap, the tablist keeps growing internally without necessarily overflowing ITSELF
    // (its own scrollWidth can equal its clientWidth because nothing clips it), while the CARD
    // around it does overflow — exactly the QA screenshot 33582 (tabs cut off by the drawer
    // edge). A mutation test proved this: asserting on `.attempt-tabs__tablist` alone stayed
    // green under `flex-wrap: nowrap`; asserting on `.attempt-tabs` went red as expected.
    const card = page.locator('.attempt-tabs');

    // The drawer slides in (CSS transition), so an immediate measurement can catch it mid-slide —
    // retry until the layout has settled rather than asserting on a single, possibly-transient frame.
    await expect(async () => {
      const cardBox = await card.boundingBox();
      if (!cardBox) {
        throw new Error('.attempt-tabs card not found in the DOM');
      }
      const tabBoxes = await tabs.evaluateAll((nodes) =>
        nodes.map((node) => node.getBoundingClientRect())
      );
      for (const box of tabBoxes) {
        expect(box.left).toBeGreaterThanOrEqual(cardBox.x - 1);
        expect(box.right).toBeLessThanOrEqual(cardBox.x + cardBox.width + 1);
      }
    }).toPass({ timeout: 5000 });

    const overflow = await card.evaluate((el) => ({
      scrollWidth: el.scrollWidth,
      clientWidth: el.clientWidth,
    }));
    expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth + 1);
  });
});
