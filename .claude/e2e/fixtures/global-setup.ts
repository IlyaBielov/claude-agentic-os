import { chromium, type Browser } from '@playwright/test';
import { existsSync, mkdirSync, statSync } from 'node:fs';
import { dirname } from 'node:path';
import { AUTH_TOKEN_STORAGE_KEY, loginViaUi } from './login.js';
import { statePath, type Role } from './roles.js';

/** Reuse a saved session for this long before logging in again. */
const MAX_AGE_MS = Number(process.env.E2E_STATE_MAX_AGE_H ?? 8) * 3_600_000;

const VIEWPORT = { width: 1920, height: 1080 };

/**
 * Logs in once per role and caches the browser state, so specs start signed in.
 * Roles come from E2E_ROLES (scripts/e2e.sh derives them from the specs about to run).
 */
export default async function globalSetup(): Promise<void> {
  const roles = (process.env.E2E_ROLES ?? '')
    .split(',')
    .map((r) => r.trim())
    .filter(Boolean) as Role[];

  // A guest-only capability needs no session at all — do not log anyone in for it.
  if (roles.length === 0) return;

  const baseURL = process.env.E2E_BASE_URL!;
  const browser = await chromium.launch();

  try {
    for (const role of roles) {
      const file = statePath(role);

      if (isFresh(file) && (await sessionStillWorks(browser, baseURL, file))) {
        console.log(`  · auth ${role}: reusing cached session`);
        continue;
      }

      console.log(`  · auth ${role}: signing in at ${baseURL}`);
      const context = await browser.newContext({ baseURL, viewport: VIEWPORT });
      try {
        await loginViaUi(await context.newPage(), role);
        mkdirSync(dirname(file), { recursive: true });
        await context.storageState({ path: file });
      } finally {
        await context.close();
      }
    }
  } finally {
    await browser.close();
  }
}

function isFresh(file: string): boolean {
  if (process.env.E2E_FRESH_LOGIN === '1' || !existsSync(file)) return false;
  return Date.now() - statSync(file).mtimeMs < MAX_AGE_MS;
}

/**
 * Age is not proof a session is alive, and neither is the URL the app lands on — a logged-out
 * visitor gets the public `/homepage`, which looks exactly like a successful landing. What
 * actually decides it is whether the app's token is readable AT THIS ORIGIN: `.state/` is keyed
 * by origin precisely because a session captured on another worktree's port restores as an empty
 * localStorage. A dead session is otherwise silent until mid-test, where it shows up as the
 * signup screen and reads like an FE regression. (ISTL-7542, 2026-09-01.)
 */
async function sessionStillWorks(browser: Browser, baseURL: string, file: string): Promise<boolean> {
  const context = await browser.newContext({ baseURL, storageState: file, viewport: VIEWPORT });
  try {
    const page = await context.newPage();
    await page.goto('/', { waitUntil: 'domcontentloaded' });

    const token = await page.evaluate(
      (key) => window.localStorage.getItem(key),
      AUTH_TOKEN_STORAGE_KEY,
    );
    if (!token) {
      console.log(`  · cached session carries no ${AUTH_TOKEN_STORAGE_KEY} at ${baseURL} — signing in again`);
      return false;
    }

    // A token the backend has since rejected bounces the app to /auth on its own.
    await page.waitForTimeout(1_500);
    if (new URL(page.url()).pathname.startsWith('/auth')) {
      console.log(`  · cached session was rejected (bounced to ${page.url()}) — signing in again`);
      return false;
    }
    return true;
  } catch {
    return false;
  } finally {
    await context.close();
  }
}
