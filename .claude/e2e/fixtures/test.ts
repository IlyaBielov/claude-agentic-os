import { test as base, expect, type ConsoleMessage, type Response } from '@playwright/test';
import { statePath, type Role } from './roles.js';

export { expect };
export type { Role };

/**
 * Sign the whole spec file in as a role:
 *   test.use(asRole('wholesaler'));
 * Omit it entirely for a guest-facing capability — then nobody is logged in at all.
 */
export function asRole(role: Role) {
  return { storageState: statePath(role) };
}

type RuntimeIgnore = { pattern: RegExp; reason: string };

type Guards = {
  /** Console errors seen in this test. Attached to the report; assert with expectNoConsoleErrors. */
  consoleErrors: string[];
  /** Uncaught exceptions and 5xx / failed requests. These fail the test on their own. */
  runtimeFailures: string[];
  /**
   * Excuse ONE known-bad request from the runtime guard, by pattern and with a reason:
   *   allowRuntimeFailure(/\/api\/v2\/cart\/summary/, 'pre-existing 502 from the monorepo gateway');
   *
   * Use this instead of the wholesale `allow-runtime-failures` annotation. Disabling the guard
   * outright means the NEXT fault this page develops — including one your own change caused —
   * lands silently, which is how a suite stops being worth reading. The reason is recorded as a
   * test annotation, so an excuse stays visible in the report rather than hiding in the source.
   */
  allowRuntimeFailure: (pattern: RegExp, reason: string) => void;
};

/** Internal: the per-test ignore list `allowRuntimeFailure` writes and `runtimeFailures` reads. */
type Internals = { runtimeIgnores: RuntimeIgnore[]; superseded: void };

/**
 * Requirements the ticket under test MODIFIES or REMOVES (`e2e.sh run --key` reads them from its
 * scenarios.md delta into E2E_SUPERSEDED). On that ticket's tree the promoted describe of such a
 * requirement asserts behavior the ticket deliberately changed, so it is skipped — visibly, with the
 * reason — and the ticket's pending file carries the new version. /dev-spec-sync later cuts the old
 * describe for good, exactly as it replaces the requirement in spec.md.
 */
const SUPERSEDED: ReadonlySet<string> = new Set(
  (JSON.parse(process.env.E2E_SUPERSEDED || '[]') as string[]).map((n) => n.trim()),
);
const requirementName = (title: string) => title.replace(/^Requirement:\s*/, '').trim();

/**
 * Promoted tests red on 2+ trees for 2+ days and green nowhere since (`e2e.sh run` passes them from
 * `e2e-record.py quarantine`; empty under --diff / --grep / --no-quarantine). They are broken for every
 * ticket, so a verify round must not pay to re-prove they are "not ours" — skipped, with the reason in
 * the report, and listed by `e2e.sh status` until a --diff run sees them green again.
 */
type Quarantined = { file: string; title: string; trees: number; since: string };
const QUARANTINE: readonly Quarantined[] = (() => {
  try {
    return JSON.parse(process.env.E2E_QUARANTINE || '[]') as Quarantined[];
  } catch {
    return []; // a broken list must not take the whole suite down: nothing is skipped
  }
})();

/**
 * Two different things get watched, and they are NOT the same severity:
 *
 *  - An uncaught exception or a 5xx is the app breaking. It fails the test, always.
 *  - A console error is a smell. This app logs benign ones on healthy pages, so failing
 *    on them would make the suite cry wolf until nobody reads it. They are attached to
 *    the report instead — and a test that genuinely owns console cleanliness opts in
 *    with expectNoConsoleErrors().
 */
export const test = base.extend<Guards & Internals>({
  superseded: [
    async ({}, use, testInfo) => {
      const pending = /\.pending\.spec\.ts$/.test(testInfo.file);
      // titlePath = [file, ...describes, title]; the requirement is the top-level describe.
      const hit = !pending && SUPERSEDED.size > 0
        ? testInfo.titlePath.slice(1, -1).map(requirementName).find((t) => SUPERSEDED.has(t))
        : undefined;
      testInfo.skip(!!hit, `superseded by ${process.env.E2E_KEY}: «${hit}» is MODIFIED/REMOVED in its delta`);
      const title = testInfo.titlePath.slice(1).join(' › ');
      const q = pending ? undefined : QUARANTINE.find((e) => e.title === title && testInfo.file.endsWith(`/${e.file}`));
      testInfo.skip(!!q, `quarantined: red on ${q?.trees} trees since ${q?.since?.slice(0, 10)} — not this ticket's`);
      await use();
    },
    { auto: true },
  ],

  runtimeIgnores: async ({}, use) => {
    await use([]);
  },

  allowRuntimeFailure: async ({ runtimeIgnores }, use, testInfo) => {
    await use((pattern: RegExp, reason: string) => {
      runtimeIgnores.push({ pattern, reason });
      testInfo.annotations.push({
        type: 'ignored-runtime-failure',
        description: `${pattern} — ${reason}`,
      });
    });
  },

  consoleErrors: [
    async ({ page }, use, testInfo) => {
      const errors: string[] = [];
      const onConsole = (msg: ConsoleMessage) => {
        if (msg.type() === 'error') errors.push(msg.text());
      };
      page.on('console', onConsole);

      await use(errors);

      page.off('console', onConsole);
      if (errors.length) {
        await testInfo.attach('console-errors.txt', {
          body: errors.join('\n'),
          contentType: 'text/plain',
        });
      }
    },
    { auto: true },
  ],

  runtimeFailures: [
    async ({ page, runtimeIgnores }, use, testInfo) => {
      const failures: string[] = [];
      const onPageError = (err: Error) => failures.push(`uncaught: ${err.message}`);
      const onResponse = (res: Response) => {
        if (res.status() >= 500) failures.push(`${res.status()} ${res.url()}`);
      };
      page.on('pageerror', onPageError);
      page.on('response', onResponse);
      page.on('requestfailed', (req) => {
        // A navigation the test itself abandons is not the app failing.
        if (req.failure()?.errorText !== 'net::ERR_ABORTED') {
          failures.push(`${req.failure()?.errorText} ${req.url()}`);
        }
      });

      await use(failures);

      page.off('pageerror', onPageError);
      page.off('response', onResponse);
      // Don't pile onto a test that already failed — the first failure is the real story.
      if (testInfo.status === 'failed' || testInfo.status === 'timedOut') return;
      if (testInfo.annotations.some((a) => a.type === 'allow-runtime-failures')) return;

      const excused = failures.filter((f) => runtimeIgnores.some((i) => i.pattern.test(f)));
      if (excused.length) {
        await testInfo.attach('excused-runtime-failures.txt', {
          body: excused.join('\n'),
          contentType: 'text/plain',
        });
      }
      const real = failures.filter((f) => !runtimeIgnores.some((i) => i.pattern.test(f)));
      expect(real, 'uncaught exceptions / server errors during this test').toEqual([]);
    },
    { auto: true },
  ],
});

/** Opt in where console cleanliness is part of the contract. */
export function expectNoConsoleErrors(consoleErrors: string[], ignore: RegExp[] = []): void {
  const real = consoleErrors.filter((e) => !ignore.some((re) => re.test(e)));
  expect(real, 'console errors during this test').toEqual([]);
}
