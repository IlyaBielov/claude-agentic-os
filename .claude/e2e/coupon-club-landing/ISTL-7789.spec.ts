import { test, expect, asRole } from '../fixtures/test.js';
import type { Locator, Page } from '@playwright/test';

/**
 * Capability: coupon-club-landing. Pending tests of ISTL-7789 — the MODIFIED requirement
 * "Persistent on-screen positioning": on desktop the card follows the scroll direction (down: header+24,
 * up: viewport bottom - 24), gliding to the new edge at a flip (no glide under reduced motion).
 * "Design-position overlap" and "Mobile bottom bar" are carried over from the promoted file; the bar
 * test additionally waits for the bars-hidden transition and asserts the bar sits at the bottom.
 */
test.use(asRole('admin'));

const ROUTE = '/coupon-club';
const POPUP = 'feedback-call-popup';
const BENEFITS = '.coupon-club-hero__benefits';
const LANDING_FLAG = 'cc-landings-new';
const REDESIGN_ARM = 2;
const GB_FEATURES = /cdn\.growthbook\.io\/api\/features\//;
const GB_STREAM = /cdn\.growthbook\.io\/sub\//;
const NOISE = /favicon-test\.png|localhost:4200|\/api\/v2\/|hs-scripts\.com|s3\.amazonaws\.com/;
const INSET = 24;

type Rect = { top: number; bottom: number; left: number; right: number };

test.beforeEach(async ({ page }) => {
  await page.route(NOISE, (route) => route.abort('aborted'));
});

test.describe('Requirement: Persistent on-screen positioning', () => {
  test('Scenario: Desktop pinning through a full scroll', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await gotoLanding(page);

    const popup = page.getByTestId(POPUP);
    const viewport = page.viewportSize()!.height;

    // Rest anchor unchanged: card top 20px above the hero benefits block (may be below the fold).
    const resting = await rectOf(popup);
    const benefitsRest = await rectOf(page.locator(BENEFITS));
    expect(Math.abs(resting.top - (benefitsRest.top - 20)), 'rest anchor').toBeLessThanOrEqual(1);

    const headerBottom = await headerBottomOf(page);
    const pinnedTop = headerBottom + INSET;
    const pageHeight = await page.evaluate(() => document.documentElement.scrollHeight);

    let pinnedTopValue: number | null = null;
    for (let step = 0; step <= 8; step++) {
      const y = Math.round(((pageHeight - viewport) * step) / 8);
      await page.evaluate((to) => window.scrollTo(0, to), y);
      await page.waitForFunction((to) => Math.abs(window.scrollY - to) <= 1, y);
      await settle(page);

      const now = await rectOf(popup);
      const railNow = await rectOf(page.locator('app-feedback-call-popup'));
      expect(now.top, `card under the header at scrollY=${y}`).toBeGreaterThanOrEqual(headerBottom - 1);
      expect(now.bottom, `card on screen at scrollY=${y}`).toBeLessThanOrEqual(viewport + 1);
      expect(now.bottom, `card inside the sheet at scrollY=${y}`).toBeLessThanOrEqual(railNow.bottom + 1);

      if (pinnedTopValue === null && Math.abs(now.top - pinnedTop) <= 1) pinnedTopValue = now.top;
      else if (pinnedTopValue !== null && now.bottom < railNow.bottom - INSET + 1 && now.top <= pinnedTop + 1) {
        expect(Math.abs(now.top - pinnedTopValue), `pinned top constant at scrollY=${y}`).toBeLessThanOrEqual(1);
      }
    }

    expect(pinnedTopValue, 'the card must pin at header bottom + 24 at least once').not.toBeNull();
  });

  test('Scenario: Scrolling up pins the card to the viewport bottom', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await gotoLanding(page);
    const popup = page.getByTestId(POPUP);
    const viewport = page.viewportSize()!.height;
    const headerBottom = await headerBottomOf(page);
    const pinnedTop = headerBottom + INSET;
    const lineBottom = viewport - INSET;

    // Mid-page, top mode.
    await page.evaluate(() => window.scrollTo(0, 2400));
    await page.waitForFunction(() => Math.abs(window.scrollY - 2400) <= 1);
    await glide(page);
    expect(Math.abs((await rectOf(popup)).top - pinnedTop), 'top mode before the flip').toBeLessThanOrEqual(1);

    for (let i = 0; i < 6; i++) {
      await stepScroll(page, -100);
      await glide(page);
      const now = await rectOf(popup);
      expect(Math.abs(now.bottom - lineBottom), `bottom at the line from the first up step (step ${i})`).toBeLessThanOrEqual(1);
      expect(now.top, `at or below the header (up step ${i})`).toBeGreaterThanOrEqual(headerBottom - 1);
    }
    for (let i = 0; i < 6; i++) {
      await stepScroll(page, 100);
      await glide(page);
      const now = await rectOf(popup);
      expect(Math.abs(now.top - pinnedTop), `top at header+24 from the first down step (step ${i})`).toBeLessThanOrEqual(1);
    }
  });

  test('Scenario: A direction change glides the card to the new edge', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await gotoLanding(page);
    const popup = page.getByTestId(POPUP);
    const viewport = page.viewportSize()!.height;
    const headerBottom = await headerBottomOf(page);
    const pinnedTop = headerBottom + INSET;
    const lineBottom = viewport - INSET;

    await page.evaluate(() => window.scrollTo(0, 2400));
    await page.waitForFunction(() => Math.abs(window.scrollY - 2400) <= 1);
    await glide(page);
    await page.mouse.move(700, 450);

    // Real wheel input: the glide must start promptly, not after an unrelated event.
    const up = await wheelAndSample(page, -100);
    expect(up.animationStartDelay, 'the glide starts within 100ms of the wheel scroll').not.toBeNull();
    expect(up.animationStartDelay!, 'the glide starts within 100ms of the wheel scroll').toBeLessThanOrEqual(100);
    const upFinal = up.samples.at(-1)!.top;
    expect(Math.abs(upFinal + 218 - lineBottom), 'rests at the bottom line').toBeLessThanOrEqual(1);
    const upMid = sampleNear(up.samples, 125);
    expect(upMid.top, 'mid-glide below the old top').toBeGreaterThan(up.from + 1);
    expect(upMid.top, 'mid-glide above the final top').toBeLessThan(upFinal - 1);
    expect(settledBy(up.samples, upFinal), 'settled within 400ms').toBeLessThanOrEqual(400);

    const down = await wheelAndSample(page, 100);
    expect(down.animationStartDelay, 'the reverse glide starts within 100ms').not.toBeNull();
    expect(down.animationStartDelay!, 'the reverse glide starts within 100ms').toBeLessThanOrEqual(100);
    const downFinal = down.samples.at(-1)!.top;
    expect(Math.abs(downFinal - pinnedTop), 'rests at header+24').toBeLessThanOrEqual(1);
    const downMid = sampleNear(down.samples, 125);
    expect(downMid.top, 'reverse mid-glide above the old top').toBeLessThan(down.from - 1);
    expect(downMid.top, 'reverse mid-glide below the final top').toBeGreaterThan(downFinal + 1);
    expect(settledBy(down.samples, downFinal), 'reverse settled within 400ms').toBeLessThanOrEqual(400);

    // A reversal DURING a running glide continues from where the card is drawn — no teleport.
    await page.emulateMedia({ reducedMotion: 'no-preference' });
    await page.evaluate(() => window.scrollBy(0, -100));
    await glide(page);
    await page.evaluate(() => window.scrollBy(0, 100));
    await glide(page);
    const bottomTop = lineBottom - 218;
    for (const delay of [60, 100, 150]) {
      await page.evaluate(() => window.scrollTo(0, 2400));
      await page.waitForFunction(() => Math.abs(window.scrollY - 2400) <= 1);
      await glide(page);
      // The rAF is requested from a scroll listener registered AFTER the app's, so it runs after the
      // component's update and reads the PAINTED frame (a rAF re-armed in the previous frame cannot).
      const reversal = await page.evaluate(
        ({ sel, ms }) =>
          new Promise<{ top: number; anims: number; t: number }[]>((resolve) => {
            const el = document.querySelector(sel)!;
            const frames: { top: number; anims: number; t: number }[] = [];
            let live = 0;
            const read = () => {
              frames.push({ top: el.getBoundingClientRect().top, anims: el.getAnimations().length, t: performance.now() });
              if (--live > 0) requestAnimationFrame(read);
              else resolve(frames);
            };
            // Registered after the app's own scroll handler, so every rAF it requests runs after the
            // component's update and reads the painted frame.
            const onScroll = () => {
              if (live === 0) {
                live = 70;
                requestAnimationFrame(read);
              }
            };
            window.addEventListener('scroll', onScroll, { once: true });
            window.scrollBy(0, -100);
            setTimeout(() => window.scrollBy(0, 100), ms);
          }),
        { sel: `[data-testid="${POPUP}"]`, ms: delay },
      );
      const tops = reversal.map((f) => f.top);
      const trace = reversal.map((f) => `${Math.round(f.top)}/${f.anims}@${Math.round(f.t - reversal[0].t)}`).join(',');
      // A frame that arrives >50ms late is a main-thread stall (the glide advances by wall time), not a teleport.
      const maxJump = Math.max(
        ...reversal.slice(1).map((f, i) => (f.t - reversal[i].t > 50 ? 0 : Math.abs(f.top - reversal[i].top))),
      );
      expect(maxJump, `reversal after ${delay}ms never teleports (max one-frame step): ${trace}`).toBeLessThanOrEqual(80);
      const flash = reversal.filter(
        (f) => f.anims === 0 && Math.abs(f.top - pinnedTop) > 1 && Math.abs(f.top - bottomTop) > 1,
      );
      expect(flash, `no painted frame sits off the rest edges with 0 animations (${delay}ms): ${trace}`).toHaveLength(0);
      expect(Math.abs(tops.at(-1)! - pinnedTop), `settles back at header+24 (${delay}ms)`).toBeLessThanOrEqual(1);
    }

    // Reduced motion: no intermediate position.
    await page.emulateMedia({ reducedMotion: 'reduce' });
    const reduced = await wheelAndSample(page, -100);
    const redFinal = reduced.samples.at(-1)!.top;
    expect(Math.abs(redFinal + 218 - lineBottom), 'reduced motion: rests at the bottom line').toBeLessThanOrEqual(1);
    // Samples at t≈0 are read in the scroll event's own frame, before change detection applies the flip.
    const between = reduced.samples.filter((s) => s.t > 1 && s.top > reduced.from + 1 && s.top < redFinal - 1);
    expect(between, 'reduced motion: no intermediate position').toHaveLength(0);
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
      // minimum — parking the block at the viewport BOTTOM, away from where the sticky card sits — and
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
    // "Bottom bar": the anchor sits in the bottom strip (above the 85px nav), not merely fixed somewhere.
    expect(anchored, 'bar anchored at the viewport bottom').toBeGreaterThanOrEqual(800 - 85 - 1);
    expect(anchored, 'bar anchored inside the viewport').toBeLessThanOrEqual(800);
    for (const y of [0, 300, 600, 1000, 99_999, 600]) {
      await page.evaluate((to) => window.scrollTo(0, to), y);
      // The bar follows the bottom nav out of view while scrolling (a translate transition), so the
      // read waits for it to settle; settled, it is either at its anchor or slid down by the nav's
      // height, and always inside the viewport.
      await page.evaluate(() =>
        Promise.all(document.getAnimations().map((a) => a.finished.catch(() => undefined))),
      );
      const settled = Math.round((await rectOf(popup)).bottom);
      expect(settled, `bar bottom not above its anchor at scrollY=${y}`).toBeGreaterThanOrEqual(anchored - 1);
      expect(settled, `bar bottom inside the viewport at scrollY=${y}`).toBeLessThanOrEqual(800);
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
    const popup = page.getByTestId(POPUP);
    const viewport = page.viewportSize()!.height;
    const headerBottom = await headerBottomOf(page);

    const probeAt = (px: number, py: number) =>
      page.evaluate(
        ([ax, ay]) => {
          const el = document.elementFromPoint(ax, ay);
          return { tag: el?.tagName.toLowerCase() ?? null, insidePopup: !!el?.closest('app-feedback-call-popup') };
        },
        [px, py],
      );
    const expectPage = async (x: number, y: number, what: string) => {
      const hit = await probeAt(x, y);
      expect(hit.tag, `${what} resolves to page content`).not.toBeNull();
      expect(hit.insidePopup, `${what} must not be intercepted by the rail`).toBe(false);
    };

    // TOP mode: after a downward scroll, content in the column below the card.
    await page.evaluate(() => window.scrollTo(0, 1200));
    await page.waitForFunction(() => window.scrollY >= 1190);
    await settle(page);
    const topCard = await rectOf(popup);
    const railRect = await rectOf(rail);
    expect(Math.abs(topCard.top - (headerBottom + INSET)), 'card pinned at the top').toBeLessThanOrEqual(1);
    const x = Math.round((railRect.left + railRect.right) / 2);
    await expectPage(x, Math.round((topCard.bottom + viewport) / 2), 'top mode: below the card');

    // UP mode: after an upward scroll, above the card and in the 24px strip below it.
    for (let i = 0; i < 8; i++) await stepScroll(page, -100);
    const card = await rectOf(popup);
    expect(Math.abs(card.bottom - (viewport - INSET)), 'card pinned at the bottom').toBeLessThanOrEqual(1);
    await expectPage(x, Math.round((headerBottom + card.top) / 2), 'up mode: above the card');
    await expectPage(x, Math.round(card.bottom + INSET / 2), 'up mode: the strip below the card');

    const centre = await probeAt(
      Math.round((card.left + card.right) / 2),
      Math.round((card.top + card.bottom) / 2),
    );
    expect(centre.insidePopup, 'the card still receives its own clicks').toBe(true);

    // After dismissal the whole column is page content again.
    await page.getByTestId(`${POPUP}-close`).click();
    await expect(popup).toBeHidden();
    const columnYs = [
      Math.round(headerBottom + 10),
      Math.round(card.top + 10),
      Math.round((card.top + card.bottom) / 2),
      Math.round(card.bottom - 10),
      Math.round(card.bottom + INSET / 2),
      viewport - 2,
    ];
    for (const y of columnYs) await expectPage(x, y, `dismissed: column point y=${y}`);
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

async function headerBottomOf(page: Page): Promise<number> {
  return page.evaluate(() => document.querySelector('.header')?.getBoundingClientRect().bottom ?? 0);
}

/** Two animation frames: the direction flip lands one change-detection after the scroll frame. */
async function settle(page: Page): Promise<void> {
  await page.evaluate(
    () => new Promise<void>((done) => requestAnimationFrame(() => requestAnimationFrame(() => done()))),
  );
}

async function stepScroll(page: Page, dy: number): Promise<void> {
  const before = await page.evaluate(() => window.scrollY);
  const target = await page.evaluate(
    ([from, delta]) => {
      window.scrollBy(0, delta);
      return window.scrollY;
    },
    [before, dy] as const,
  );
  await page.waitForFunction((to) => Math.abs(window.scrollY - to) <= 1, target);
  await settle(page);
}

/** Wait for any card glide (<=250ms) to finish. */
async function glide(page: Page): Promise<void> {
  await page.waitForTimeout(450);
}

type Sample = { t: number; top: number };

/**
 * Real mouse-wheel step; samples the card's top every frame from just before the scroll event and
 * reports when (relative to the first scroll event) the card's own Web Animation started.
 */
async function wheelAndSample(page: Page, dy: number) {
  await page.evaluate(() => {
    const card = document.querySelector('[data-testid=feedback-call-popup]') as HTMLElement;
    const w = window as unknown as { __probe: { from: number; samples: Sample[]; scrollAt: number | null; animAt: number | null } };
    const probe = { from: card.getBoundingClientRect().top, samples: [] as Sample[], scrollAt: null as number | null, animAt: null as number | null };
    w.__probe = probe;
    window.addEventListener('scroll', () => (probe.scrollAt ??= performance.now()), { once: true });
    const t0 = performance.now();
    const tick = () => {
      const now = performance.now();
      if (probe.scrollAt !== null) {
        probe.samples.push({ t: now - probe.scrollAt, top: card.getBoundingClientRect().top });
        if (probe.animAt === null && card.getAnimations().length) probe.animAt = now;
      }
      if (now - t0 < 1500) requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  });
  await page.mouse.wheel(0, dy);
  await page.waitForTimeout(900);
  const r = await page.evaluate(() => {
    const p = (window as unknown as { __probe: { from: number; samples: Sample[]; scrollAt: number | null; animAt: number | null } }).__probe;
    return { from: p.from, samples: p.samples, animationStartDelay: p.animAt !== null && p.scrollAt !== null ? p.animAt - p.scrollAt : null };
  });
  expect(r.samples.length, 'a scroll event was observed').toBeGreaterThan(5);
  return r;
}

function sampleNear(samples: Sample[], t: number): Sample {
  return samples.reduce((best, s) => (Math.abs(s.t - t) < Math.abs(best.t - t) ? s : best));
}

/** Time of the first sample already at the final position. */
function settledBy(samples: Sample[], final: number): number {
  return samples.find((s) => Math.abs(s.top - final) <= 1)?.t ?? Infinity;
}

async function scrollToEnd(page: Page): Promise<void> {
  await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight));
  await page.waitForFunction(
    () => Math.abs(window.scrollY + window.innerHeight - document.documentElement.scrollHeight) <= 1,
  );
  await settle(page);
}

async function rectOf(locator: Locator): Promise<Rect> {
  return locator.evaluate((el) => {
    const { top, bottom, left, right } = el.getBoundingClientRect();
    return { top, bottom, left, right };
  });
}
