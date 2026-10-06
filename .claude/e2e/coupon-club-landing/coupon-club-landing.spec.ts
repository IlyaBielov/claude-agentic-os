import { test, expect, asRole } from '../fixtures/test.js';
import type { Locator, Page } from '@playwright/test';

/**
 * Capability: coupon-club-landing  ->  .claude/specs/coupon-club-landing/spec.md
 *
 * Every `describe`/`test` title is a Requirement or Scenario name from that living spec, verbatim
 * (seeded by ISTL-7537 — the spec file itself is written by /dev-spec-sync after the PR merges).
 *
 * Data discipline: the local BE reads the SHARED stl-dev database, so nothing here asserts a row
 * count, a price, or a specific coupon-club document. Every contract below is STRUCTURAL —
 * geometry, session storage, focus state — and holds for any dataset.
 *
 * Role: `admin`. The landing's non-member (`@else`) branch is what mounts the popup and the whole
 * redesigned marketing page. ilya-admin's coupon club has no `date_end`, which is what puts it on
 * that branch.
 *
 * ISTL-7537 note: the positioning scenarios used to need the `coupon-club-premium` section, which
 * was gated on `UserStore.isCcPremiumComb`. That section is deleted and its benefits list now
 * renders ungated inside the hero, so the gating no longer constrains the role choice — and the
 * scenario "Independent of the gated premium section" is RETIRED as vacuous rather than carried
 * forward asserting nothing.
 */

test.use(asRole('admin'));

/**
 * ISTL-7537: the bare route. Query-param overrides were REMOVED from the app by product decision —
 * GrowthBook alone switches the landing, and the feedback banner is simply part of the redesigned
 * landing rather than a second experiment arm. Which arm a session gets is live experiment
 * bucketing on the account id, so every test pins the redesigned arm itself (`pinRedesignArm`).
 */
const ROUTE = '/coupon-club';
const POPUP = 'feedback-call-popup';
const CLOSE = 'feedback-call-popup-close';
const CTA = 'feedback-call-popup-cta';

/** Local-storage key the dismissal persists under. Named by the Requirement itself. */
const DISMISS_KEY = 'stl-cc-feedback-call-dismissed';

/**
 * The block the card's right edge is anchored to. A raw class selector, which the authoring
 * rules allow exactly here: the Requirement under test is itself about this container's geometry,
 * so the class IS the contract's subject rather than an incidental DOM detail.
 *
 * STALE heal (ISTL-7537 redesign): this used to be the deleted `coupon-club-premium` section's
 * 960px block. The membership benefits list now lives in the hero and the anchor is its 1020px
 * container — a renamed subject, not a changed contract.
 */
const BENEFITS = '.coupon-club-hero__benefits';

/**
 * Requests that are not this app failing, aborted with `aborted` so the shared runtimeFailures
 * guard ignores them by design (`fixtures/test.ts` skips net::ERR_ABORTED) instead of the whole
 * guard being switched off for the file:
 *  - `favicon-test.png` is hardcoded against :4200 and refuses on EVERY route of this app;
 *  - the monorepo (:3001, /api/v2) is an opt-in local singleton that is frequently down, and the
 *    coupon-club landing renders fully without it;
 *  - third-party analytics/asset hosts, which Chrome's ORB blocks anyway.
 */
/**
 * ISTL-7631 turned the test into A/B/C on the numeric key `cc-landings-new`; the redesign is arm C
 * (2). Arms A/B are restored historical pages with none of the elements this suite certifies.
 */
const LANDING_FLAG = 'cc-landings-new';
const REDESIGN_ARM = 2;
const GB_FEATURES = /cdn\.growthbook\.io\/api\/features\//;
const GB_STREAM = /cdn\.growthbook\.io\/sub\//;

const NOISE = /favicon-test\.png|localhost:4200|\/api\/v2\/|hs-scripts\.com|s3\.amazonaws\.com/;

type Rect = { top: number; bottom: number; left: number; right: number };

test.beforeEach(async ({ page }) => {
  await page.route(NOISE, (route) => route.abort('aborted'));
});

test.describe('Requirement: Persistent on-screen positioning', () => {
  test('Scenario: Desktop pinning through a full scroll', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await gotoLanding(page);

    const popup = page.getByTestId(POPUP);
    const resting = await rectOf(popup);

    // Rest anchor (user decision 2026-09-03, matches the Figma frame): the card's top sits 20px
    // above the hero benefits block. At a 900px viewport that rest position may run below the
    // fold — the "wholly on screen" contract applies once the card has pinned, not at rest.
    const benefitsRest = await rectOf(page.locator(BENEFITS));
    expect(
      Math.abs(resting.top - (benefitsRest.top - 20)),
      'rest anchor: benefits top - 20',
    ).toBeLessThanOrEqual(1);

    const pageHeight = await page.evaluate(() => document.documentElement.scrollHeight);
    const viewport = page.viewportSize()!.height;

    /**
     * STALE heal (ISTL-7537 redesign): this loop used to demand the card hold its scrollY=0
     * position for the WHOLE scroll. The Requirement never said that — it says the popup "remains
     * fully on screen the whole time, pinned below the fixed header". The redesign deliberately
     * rests the card lower (beside the hero benefits list) and lets it ride up until it reaches
     * its sticky stop, so the old assertion was stricter than the contract, not a regression.
     * What is certified now: it never leaves the viewport, and ONCE PINNED it does not move again.
     */
    let pinnedTop: number | null = null;

    // Nine steps from the top to the last full screen — enough to pass the header and the footer,
    // which is where a viewport-fixed or statically-placed card would drift.
    for (let step = 0; step <= 8; step++) {
      const y = Math.round(((pageHeight - viewport) * step) / 8);
      await page.evaluate((to) => window.scrollTo(0, to), y);
      await page.waitForFunction((to) => Math.abs(window.scrollY - to) <= 1, y);

      const now = await rectOf(popup);

      // The first step that lifts the card off its resting offset is where it has pinned.
      if (pinnedTop === null && now.top < resting.top - 1) {
        pinnedTop = now.top;
      }
      if (pinnedTop !== null) {
        expect(Math.abs(now.top - pinnedTop), `card top at scrollY=${y}`).toBeLessThanOrEqual(1);
      }

      // …its top never leaves the viewport, and once pinned the whole card stays on screen.
      expect(now.top, `card top on screen at scrollY=${y}`).toBeGreaterThanOrEqual(0);
      if (pinnedTop !== null) {
        expect(now.bottom, `card bottom on screen at scrollY=${y}`).toBeLessThanOrEqual(viewport);
      }
    }

    // Sticky at all: a card that never pinned would satisfy every assertion above by simply
    // scrolling away with the page, so the pin itself has to be proven.
    expect(pinnedTop, 'the card must reach a pinned position during the scroll').not.toBeNull();

    // Under the header, never over it: the card clears the fixed header instead of outranking it.
    const headerBottom = await page.evaluate(
      () => document.querySelector('.header')?.getBoundingClientRect().bottom ?? 0,
    );
    expect(pinnedTop!).toBeGreaterThanOrEqual(headerBottom);
  });

  /**
   * The regression this suite exists for. The card's right offset must TRACK the benefits block at
   * every desktop width, not just at the sheet's 1350px cap — a fixed 195px shipped once and was
   * ~98px adrift at 1440, the ticket's own primary viewport.
   */
  test('Scenario: Design-position overlap of the benefits text', async ({ page }) => {
    for (const width of [1440, 1920]) {
      await page.setViewportSize({ width, height: 900 });
      await gotoLanding(page);

      const benefits = page.locator(BENEFITS);
      const popup = page.getByTestId(POPUP);

      // Bring the block level with the sticky card. `scrollIntoViewIfNeeded` would only scroll the
      // minimum — parking the block at the viewport BOTTOM, below a card pinned near the top — and
      // the resulting miss would be an artifact of the scroll position, not of the layout.
      await benefits.scrollIntoViewIfNeeded();
      const cardTop = (await rectOf(popup)).top;
      await page.evaluate(
        ([sel, target]) => {
          const rect = document.querySelector(sel as string)!.getBoundingClientRect();
          window.scrollBy(0, rect.top - (target as number));
        },
        [BENEFITS, cardTop + 10] as const,
      );

      const popupRect = await rectOf(popup);
      const benefitsRect = await rectOf(benefits);

      // Right edges align — this is the anchor the design specifies, and the half that regressed.
      expect(
        Math.abs(popupRect.right - benefitsRect.right),
        `right-edge delta @${width}`,
      ).toBeLessThanOrEqual(1);

      // …and the card genuinely sits OVER the block rather than merely sharing an edge with it.
      const overlapX =
        Math.min(popupRect.right, benefitsRect.right) - Math.max(popupRect.left, benefitsRect.left);
      const overlapY =
        Math.min(popupRect.bottom, benefitsRect.bottom) - Math.max(popupRect.top, benefitsRect.top);
      expect(overlapX, `horizontal overlap @${width}`).toBeGreaterThan(0);
      expect(overlapY, `vertical overlap @${width}`).toBeGreaterThan(0);
    }
  });

  test('Scenario: Mobile bottom bar', async ({ page }) => {
    await page.setViewportSize({ width: 375, height: 800 });
    await gotoLanding(page);

    const popup = page.getByTestId(POPUP);
    const host = page.locator('app-feedback-call-popup');

    expect(await host.evaluate((el) => getComputedStyle(el).position)).toBe('fixed');

    // Pinned to the viewport bottom at every scroll position — the desktop sticky rail would
    // scroll away here. The exact inset is not asserted (it differs by breakpoint); that it never
    // MOVES is the contract.
    const anchored = Math.round((await rectOf(popup)).bottom);
    for (const y of [0, 300, 600, 1000, 99_999]) {
      await page.evaluate((to) => window.scrollTo(0, to), y);
      expect(Math.round((await rectOf(popup)).bottom), `bar bottom at scrollY=${y}`).toBe(anchored);
      await expect(popup).toBeVisible();
    }

    // Being on screen is not the same as being USABLE. The app mounts its own fixed
    // `app-bottom-nav` at this width with a HIGHER z-index, so a bar that merely reports a visible
    // rect can still have its CTA buried under the nav — which is exactly what a 12px inset did.
    const buried = await page.evaluate(() => {
      const cta = document.querySelector('[data-testid=feedback-call-popup-cta]')!.getBoundingClientRect();
      const hit = document.elementFromPoint(cta.left + cta.width / 2, cta.top + cta.height / 2);
      const nav = document.querySelector('app-bottom-nav');
      const navRect = nav && getComputedStyle(nav).display !== 'none' ? nav.getBoundingClientRect() : null;
      return {
        // `!!`, not `!== null`: `closest()` on a null hit yields `undefined`, and `undefined !== null`
        // is true — which would pass this assertion for a bar that is off-screen entirely.
        hitsCta: !!hit?.closest('[data-testid=feedback-call-popup-cta]'),
        onScreen: cta.top >= 0 && cta.bottom <= window.innerHeight,
        overlapsNav: navRect ? cta.bottom > navRect.top : false,
      };
    });
    expect(buried.onScreen, 'the CTA must be inside the viewport').toBe(true);
    expect(buried.hitsCta, 'the CTA must receive its own click, not the bottom nav').toBe(true);
    expect(buried.overlapsNav, 'the bar must clear the fixed bottom nav').toBe(false);
  });

  test('Scenario: The invisible rail never blocks the page', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await gotoLanding(page);

    const rail = page.locator('app-feedback-call-popup');

    /**
     * STALE heal (ISTL-7537 redesign): the probe used to be `cardRect.bottom + 120` measured at
     * rest. The redesign rests the card lower in the hero, which pushed that point to y≈1002 on a
     * 900px viewport — `elementFromPoint` returned null because the probe was off-screen, not
     * because the rail swallowed the click. Scrolling until the card pins puts a real strip of
     * page under it again, which is the geometry the Requirement is actually about.
     */
    await page.evaluate(() => window.scrollTo(0, 900));
    await page.waitForFunction(() => window.scrollY >= 890);

    const railRect = await rectOf(rail);
    const cardRect = await rectOf(page.getByTestId(POPUP));
    const viewport = page.viewportSize()!.height;

    // A point inside the rail column but BELOW the card — the strip a naive full-height overlay
    // would swallow clicks in — kept strictly inside the viewport.
    const x = Math.round((railRect.left + railRect.right) / 2);
    const y = Math.round((cardRect.bottom + viewport) / 2);
    expect(y, 'the probe must sit below the card and inside the viewport').toBeGreaterThan(cardRect.bottom);

    const hit = await page.evaluate(
      ([px, py]) => {
        const el = document.elementFromPoint(px, py);
        return {
          tag: el?.tagName.toLowerCase() ?? null,
          insidePopup: !!el?.closest('app-feedback-call-popup'),
        };
      },
      [x, y],
    );

    expect(hit.tag, 'a point below the card must resolve to real page content').not.toBeNull();
    expect(hit.insidePopup, 'the invisible rail must not intercept the click').toBe(false);

    // The card itself still takes its own clicks back.
    const overCard = await page.evaluate(
      ([px, py]) => !!document.elementFromPoint(px, py)?.closest('app-feedback-call-popup'),
      [Math.round((cardRect.left + cardRect.right) / 2), Math.round((cardRect.top + cardRect.bottom) / 2)],
    );
    expect(overCard, 'the card must still receive its own clicks').toBe(true);
  });
});

test.describe('Requirement: Session-scoped dismissal', () => {
  test('Scenario: New session shows the popup again', async ({ page, browser }) => {
    await gotoLanding(page);

    await page.getByTestId(CLOSE).click();
    await expect(page.getByTestId(POPUP)).toHaveCount(0);
    // ISTL-7537 round 21: the dismissal moved from sessionStorage to localStorage — the banner is
    // part of the redesigned landing and localStorage is what marks it as dismissed.
    expect(await page.evaluate((key) => localStorage.getItem(key), DISMISS_KEY)).toBe('true');

    // A context seeded from the SAVED signed-in state carries no dismissal (the click above wrote
    // it only into this context), so the banner is back — the boundary the Requirement draws.
    const fresh = await browser.newContext({
      storageState: asRole('admin').storageState,
    });
    try {
      const freshPage = await fresh.newPage();
      await freshPage.route(NOISE, (route) => route.abort('aborted'));
      await gotoLanding(freshPage);
      await expect(freshPage.getByTestId(POPUP)).toBeVisible();
      expect(await freshPage.evaluate((key) => localStorage.getItem(key), DISMISS_KEY)).toBeNull();
    } finally {
      await fresh.close();
    }
  });
});

test.describe('Requirement: Popup accessibility', () => {
  /**
   * The other regression worth a permanent test: `src/styles.scss` zeroes `outline` for `body *`
   * and `body *:focus`, so a control that does not re-declare its own ring silently ships with no
   * visible focus at all — on this card's near-black navy, that is the whole affordance.
   */
  test('Scenario: Keyboard operation', async ({ page }) => {
    await gotoLanding(page);

    for (const testId of [CLOSE, CTA]) {
      await expectFocusRing(page, page.getByTestId(testId), testId);
    }

    // Reachable and operable, not just outlined: Enter on the focused close dismisses the card.
    await page.getByTestId(CLOSE).focus();
    await page.keyboard.press('Enter');
    await expect(page.getByTestId(POPUP)).toHaveCount(0);
  });
});

test.describe('Requirement: Popup re-anchored to the hero benefits list', () => {
  /**
   * The half the horizontal anchor cannot prove. The rail's vertical offset was tuned so the card
   * RESTS beside the benefits list; get it wrong and the card parks over the plans row at first
   * paint, silently sitting on top of a buy CTA. Nothing else in this suite scrolls to zero and
   * looks at what the plan buttons are underneath.
   */
  test('Scenario: Resting position never covers a plan CTA', async ({ page }) => {
    for (const width of [1440, 1920]) {
      await page.setViewportSize({ width, height: 900 });
      await gotoLanding(page);
      // No scrolling on purpose: the Requirement is about the RESTING position at first paint.

      const ctas = page.locator('app-hero-plan-card').getByRole('button');
      const count = await ctas.count();
      expect(count, `hero plan CTAs @${width}`).toBeGreaterThan(0);

      for (let i = 0; i < count; i++) {
        const rect = await rectOf(ctas.nth(i));
        const hit = await page.evaluate(
          ([px, py]) => {
            const el = document.elementFromPoint(px, py);
            return {
              found: !!el,
              insidePopup: !!el?.closest('app-feedback-call-popup'),
            };
          },
          [Math.round((rect.left + rect.right) / 2), Math.round((rect.top + rect.bottom) / 2)],
        );

        // Guards the assertion below against passing vacuously: an off-screen CTA also resolves to
        // nothing, and "nothing" is not "not the popup".
        expect(hit.found, `plan CTA ${i} @${width} must be on screen`).toBe(true);
        expect(hit.insidePopup, `plan CTA ${i} @${width} must not sit under the popup`).toBe(false);
      }
    }
  });
});

/**
 * RETIRED, not healed (ISTL-7537, 2026-09-02): this file used to carry
 * `Requirement: Restyled sections preserve their behavior` ->
 * `Scenario: Calculator still works after the re-host`, which drove an `input[type=range]`.
 * The calculator was NOT re-hosted — design node `60106:12840` replaces its whole interaction
 * model (sliders -> checkbox + stepper; one savings figure -> an itemized card with a membership
 * line and its own CTA), so that scenario was removed from the contract rather than its locators
 * patched. A slider-driving test greened against a component that no longer has sliders would be
 * the exact self-approval `rules/tdd-bdd.md` forbids. The behaviour it half-covered now has eight
 * unit specs in `coupon-club-calculator.component.spec.ts`; what genuinely needs a running app is
 * the CTA's scroll, below.
 */
test.describe('Requirement: Savings calculator by lead count', () => {
  test('Scenario: Start Saving Today scrolls to the plans row', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await gotoLanding(page);

    const calculator = page.locator('app-coupon-club-calculator-section');
    await expect(calculator, 'the calculator must be mounted in its own section').toHaveCount(1);
    expect(
      await calculator.locator('input[type=range]').count(),
      'the rebuilt calculator has no sliders left',
    ).toBe(0);

    const plans = page.locator('#coupon-club-plans');
    await expect(plans, 'the CTA needs its scroll target on the page').toHaveCount(1);

    // Out of view first, so the scroll has somewhere to travel and cannot pass vacuously.
    await page.evaluate(() => window.scrollTo(0, 0));
    await calculator.getByTestId('coupon-club-calculator-cta').scrollIntoViewIfNeeded();
    const before = await rectOf(plans);
    expect(before.top, 'plans row starts off-screen above the calculator').toBeLessThan(0);

    await calculator.getByTestId('coupon-club-calculator-cta').click();

    // The scroll is animated; poll for the settled position rather than reading it immediately.
    await expect
      .poll(async () => Math.round((await rectOf(plans)).top), {
        timeout: 5_000,
      })
      .toBeGreaterThanOrEqual(0);

    const headerBottom = await page.evaluate(
      () => document.querySelector('.header')?.getBoundingClientRect().bottom ?? 0,
    );
    const after = await rectOf(plans);
    // Below the fixed header, not tucked under it — the offset the other CTAs share exists for this.
    expect(after.top, 'plans row lands clear of the fixed header').toBeGreaterThanOrEqual(headerBottom - 1);
    expect(after.top, 'plans row is on screen').toBeLessThan(900);
  });
});

/**
 * ISTL-7537: the calculator's copy/layout fixes. All three scenarios are STRUCTURAL — text and
 * bounding-box geometry — so they hold regardless of shared stl-dev data.
 */
test.describe('Requirement: Calculator section header copy', () => {
  test('Scenario: The eyebrow reads CALCULATE YOUR SAVINGS', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 900 });
    await gotoLanding(page);

    const calculatorSection = page.locator('app-coupon-club-calculator-section');
    await calculatorSection.scrollIntoViewIfNeeded();

    await expect(
      calculatorSection.getByText('CALCULATE YOUR SAVINGS', { exact: true }),
      'the section eyebrow must read the corrected copy exactly',
    ).toHaveCount(1);

    // The whole landing, not just the section: the shipped typo lived under a template comment
    // falsely claiming it was the design's own, so the check is landing-wide.
    const landingText = await page.locator('app-coupon-club').innerText();
    expect(landingText, 'the CALCULETE typo must not survive anywhere on the landing').not.toContain(
      'CALCULETE',
    );
  });
});

test.describe('Requirement: Lead counters centred on the results card', () => {
  test('Scenario: The inputs column is centred against the results card', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 900 });
    await gotoLanding(page);

    const calculatorSection = page.locator('app-coupon-club-calculator-section');
    await calculatorSection.scrollIntoViewIfNeeded();

    const inputs = page.locator('.coupon-club-calculator__inputs');
    const results = page.locator('.coupon-club-calculator__results');

    // Polled, not a single read: scrolling the section into view is what triggers its
    // `appRevealOnScroll` reveal transition (400ms), and a rect read mid-transition is off by the
    // remaining translateY — the same reason `gotoLanding` settles animations before its own gates.
    await expect
      .poll(
        async () => {
          const i = await rectOf(inputs);
          const r = await rectOf(results);
          return Math.abs((i.top + i.bottom) / 2 - (r.top + r.bottom) / 2);
        },
        { message: 'vertical-centre delta between inputs and results', timeout: 5_000 },
      )
      .toBeLessThanOrEqual(4);
  });
});

test.describe('Requirement: Lead-type rows share one layout', () => {
  test("Scenario: The Non-exclusive stepper stays on its label's row", async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 900 });
    await gotoLanding(page);

    const calculatorSection = page.locator('app-coupon-club-calculator-section');
    await calculatorSection.scrollIntoViewIfNeeded();

    const cards = page.locator('.coupon-club-calculator__card');
    const count = await cards.count();
    expect(count, 'both lead-type cards must be mounted').toBeGreaterThanOrEqual(2);

    // The regression only shows on the longer "Non-exclusive" label, which is GrowthBook-cohort
    // gated; force that text so the geometry is exercised whichever cohort this session is in.
    await page.evaluate(() => {
      document.querySelectorAll('.coupon-club-calculator__card-label').forEach((el) => {
        if (/\bSale\b/.test(el.textContent ?? '')) el.textContent = 'Non-exclusive leads';
      });
    });

    const steppers: { left: number; right: number; width: number }[] = [];
    for (let i = 0; i < count; i++) {
      const card = cards.nth(i);
      const label = card.locator('.coupon-club-calculator__card-label');
      const stepper = card.locator('.coupon-club-calculator__stepper');

      await expect
        .poll(
          async () => {
            const l = await rectOf(label);
            const s = await rectOf(stepper);
            const stepperCenter = (s.top + s.bottom) / 2;
            return stepperCenter >= l.top && stepperCenter <= l.bottom && s.left >= l.right;
          },
          { message: `card ${i}: stepper sits on its own label's row, to its right`, timeout: 5_000 },
        )
        .toBe(true);

      const s = await rectOf(stepper);
      steppers.push({ left: s.left, right: s.right, width: s.right - s.left });
    }

    const [first, ...rest] = steppers;
    for (const [i, s] of rest.entries()) {
      expect(Math.abs(s.width - first.width), `card ${i + 1}: stepper width matches card 0`).toBeLessThanOrEqual(1);
      expect(Math.abs(s.right - first.right), `card ${i + 1}: stepper right edge aligned with card 0`).toBeLessThanOrEqual(1);
    }
  });
});

/**
 * Serve the real GrowthBook payload with only the landing key pinned to the redesigned arm. The SDK
 * boots from its localStorage cache (restored with the login state) and the streaming endpoint can
 * re-push rules mid-test, so the cache is dropped and the stream aborted — the patched fetch is the
 * only source of feature definitions.
 */
async function pinRedesignArm(page: Page): Promise<void> {
  await page.addInitScript(() => localStorage.removeItem('gbFeaturesCache'));
  await page.route(GB_STREAM, (route) => route.abort('aborted'));
  await page.route(GB_FEATURES, async (route) => {
    const response = await route.fetch();
    const payload = await response.json();
    payload.features = { ...payload.features, [LANDING_FLAG]: { defaultValue: REDESIGN_ARM } };
    await route.fulfill({ response, json: payload });
  });
}

async function gotoLanding(page: Page): Promise<void> {
  await pinRedesignArm(page);
  await page.goto(ROUTE);
  // Two gates, in this order. `app-coupon-club` proves the GrowthBook shell resolved to the redesign
  // (an unpinned or mis-pinned session fails HERE, with a readable diagnosis, instead of 30s later on a missing
  // card). The popup then proves the store finished loading: the landing host is already visible
  // while the store's spinner branch renders, so a wait on the host alone lets every geometry
  // assertion below race an empty page — which is exactly what three of these tests measured.
  await expect(page.locator('app-coupon-club')).toBeVisible({ timeout: 30_000 });
  await expect(page.getByTestId(POPUP)).toBeVisible({ timeout: 30_000 });
  // The landing animates on first paint (wave 6 motion: the card fades/rises in, the hero's blocks
  // reveal with a stagger); a rect read mid-flight is off by the remaining translateY, so every
  // geometry assertion starts from the settled page. Infinite animations (spinners) are skipped.
  await page.evaluate(() =>
    Promise.all(
      document
        .getAnimations()
        .filter((a) => a.effect?.getTiming().iterations !== Infinity)
        // `finished` rejects (AbortError) when an animation is cancelled mid-flight, e.g. a row's
        // enter keyframe replaced by its leave — that is settled too, not a failure.
        .map((a) => a.finished.catch(() => undefined)),
    ),
  );
}

async function rectOf(locator: Locator): Promise<Rect> {
  return locator.evaluate((el) => {
    const { top, bottom, left, right } = el.getBoundingClientRect();
    return { top, bottom, left, right };
  });
}

/**
 * Focus the control and assert the ring it ends up rendering.
 *
 * Two things make a single synchronous read wrong here, and both are real app behavior rather than
 * test flake: `.focus()` after a mouse-driven load does not always satisfy `:focus-visible` (hence
 * the Tab that puts the browser in keyboard modality), and `styles.scss` declares
 * `button { transition: all .3s }` globally — so the ring FADES IN, and an immediate read catches
 * `0px` / a part-way colour rather than the declared value. Polling certifies the settled state.
 */
async function expectFocusRing(page: Page, locator: Locator, label: string): Promise<void> {
  await page.keyboard.press('Tab');
  await locator.focus();
  await expect.poll(() => locator.evaluate((el) => el.matches(':focus-visible'))).toBe(true);

  await expect
    .poll(
      () =>
        locator.evaluate((el) => {
          const s = getComputedStyle(el);
          return {
            style: s.outlineStyle,
            width: s.outlineWidth,
            color: s.outlineColor,
            offset: s.outlineOffset,
          };
        }),
      { message: `focus ring on ${label}`, timeout: 5_000 },
    )
    .toEqual({
      style: 'solid',
      width: '2px',
      color: 'rgb(255, 255, 255)',
      offset: '2px',
    });
}
