import { defineConfig, devices } from '@playwright/test';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';

const HERE = dirname(fileURLToPath(import.meta.url));

/**
 * Capability-anchored acceptance suite.
 *
 * The suite NEVER starts its own server: it attaches to a serve that already runs
 * (a ticket worktree's stable port, or the user's own :4200). `scripts/e2e.sh`
 * resolves the URL and passes it as E2E_BASE_URL — the suite is not tied to any
 * ticket, which is the whole point of anchoring it to a capability.
 */
const baseURL = process.env.E2E_BASE_URL;
if (!baseURL) {
  throw new Error(
    'E2E_BASE_URL is not set. Run the suite through `bash .claude/scripts/e2e.sh run …`, ' +
      'which resolves the port from .worktrees/.ports (or takes --url).',
  );
}

/**
 * A ticket's tests stay PENDING (`<capability>/<KEY>.pending.spec.ts`) until /dev-spec-sync promotes
 * them together with the spec delta. They describe unmerged work, so they run only for their own
 * ticket (E2E_KEY, set by `e2e.sh run --key`) — anywhere else they would be red for a reason that is
 * not a regression. `e2e.sh` already passes only the right files; this is the backstop.
 */
const key = /^[A-Z][A-Z0-9]*-\d+$/.test(process.env.E2E_KEY ?? '') ? process.env.E2E_KEY : '';
const foreignPending = key
  ? new RegExp(`/(?!${key}\\.pending\\.)[^/]+\\.pending\\.spec\\.ts$`)
  : /\.pending\.spec\.ts$/;

/**
 * Where this run writes traces, the HTML report and the raw JSON: `e2e.sh` hands each run SLOT its own
 * directory (`.artifacts/runs/<KEY | localhost-<port>>`), so runs against different serves never share a
 * path and need no common lock. A bare `npx playwright test` falls back to `.artifacts/`.
 */
const ART = process.env.E2E_ARTIFACTS || resolve(HERE, '.artifacts');

export default defineConfig({
  testDir: HERE,
  testMatch: '**/*.spec.ts',
  testIgnore: ['**/node_modules/**', '**/fixtures/**', foreignPending],
  outputDir: resolve(ART, 'results'),
  snapshotPathTemplate: '{testDir}/{testFileDir}/__screenshots__/{arg}{ext}',

  // The local BE is shared with every other worktree and with the team's dev data.
  // One worker by default keeps the suite honest and gentle; raise via E2E_WORKERS.
  workers: Number(process.env.E2E_WORKERS ?? 1),
  fullyParallel: false,
  forbidOnly: true,
  retries: Number(process.env.E2E_RETRIES ?? 0),
  timeout: 45_000,
  expect: {
    timeout: 10_000,
    toHaveScreenshot: {
      // Visual baselines are approved by a human and committed by /dev-e2e baseline.
      animations: 'disabled',
      caret: 'hide',
      maxDiffPixelRatio: 0.01,
    },
  },

  globalSetup: resolve(HERE, 'fixtures/global-setup.ts'),

  reporter: [
    ['list'],
    ['json', { outputFile: resolve(ART, 'last-run.raw.json') }],
    ['html', { outputFolder: resolve(ART, 'html'), open: 'never' }],
  ],

  use: {
    baseURL,
    ...devices['Desktop Chrome'],
    viewport: { width: 1920, height: 1080 },
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
    video: 'off',
    actionTimeout: 15_000,
    navigationTimeout: 30_000,
  },

  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'], viewport: { width: 1920, height: 1080 } } }],
});
