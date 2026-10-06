import type { Page } from '@playwright/test';
import { emailFor, passwordFor, type Role } from './roles.js';

/**
 * The one place that knows how this app's sign-in looks. If the login screen is
 * redesigned, exactly one file changes — and `/dev-e2e heal` points here.
 */
export const LOGIN_ROUTE = '/auth/login';

/**
 * Where the app keeps its session. Read by global-setup to tell a live cached session from a
 * dead one BEFORE a spec runs — the token is per-origin, so this is also what catches a state
 * file captured against a different worktree's port.
 */
export const AUTH_TOKEN_STORAGE_KEY = 'stl-auth-token';

/**
 * Route a signed-in user lands on; used to confirm the session actually took.
 * `leads` is in the list because that is where a wholesaler actually lands (`/leads?page=1`) —
 * without it a SUCCESSFUL login was reported as a failed one (ISTL-7542, 2026-08-31).
 */
export const AFTER_LOGIN_PATTERN = /\/(homepage|leads|get-leads|my-leads|dashboard|game-mode)/;

export async function loginViaUi(page: Page, role: Role): Promise<void> {
  await page.goto(LOGIN_ROUTE);
  await page.getByRole('textbox', { name: /email/i }).fill(emailFor(role));
  await page.getByRole('textbox', { name: /password/i }).fill(passwordFor(role));
  await page.getByRole('button', { name: /^continue$/i }).click();

  await page.waitForURL(AFTER_LOGIN_PATTERN, { timeout: 30_000 }).catch(() => {
    throw new Error(
      `Login as "${role}" did not leave ${LOGIN_ROUTE} (still ${page.url()}). ` +
        'Wrong password, a backend that is down, or the login screen changed — check before blaming a test.',
    );
  });
}
