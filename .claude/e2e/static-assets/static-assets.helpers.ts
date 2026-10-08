import type { Browser, BrowserContext, Page, Response } from '@playwright/test';
import { asRole, expect } from '../fixtures/test.js';

export type Role = 'wholesaler' | 'guest';

/** A fresh browser context for one role (guest = no stored session). */
export async function contextFor(browser: Browser, baseURL: string, role: Role): Promise<BrowserContext> {
  return browser.newContext({
    baseURL,
    ...(role === 'guest' ? {} : asRole(role)),
  });
}

export type AssetCapture = { responses: Response[]; consoleErrors: string[] };

/** Records every /assets/img/ response and console error while the page loads. */
export function captureImageAssets(page: Page): AssetCapture {
  const capture: AssetCapture = { responses: [], consoleErrors: [] };
  page.on('response', (r) => {
    if (r.url().includes('/assets/img/')) capture.responses.push(r);
  });
  page.on('console', (m) => {
    if (m.type() === 'error') capture.consoleErrors.push(m.text());
  });
  return capture;
}

export const SMOKE_PAGES: ReadonlyArray<{ path: string; role: Role }> = [
  { path: '/auth/signup', role: 'guest' },
  { path: '/coupon-club', role: 'guest' },
  { path: '/leads', role: 'wholesaler' },
  { path: '/premium', role: 'wholesaler' },
  { path: '/issue-create', role: 'wholesaler' },
  { path: '/pro-plan', role: 'wholesaler' },
];

/** Loads a page and waits (≥ 5 s) so lazy images have been requested. */
export async function loadSettled(page: Page, path: string, capture: AssetCapture): Promise<void> {
  await page.goto(path, { waitUntil: 'load' });
  // lazy routes can render late on a busy dev server: wait for the first asset response (≤ 20 s)
  await expect.poll(() => capture.responses.length, { timeout: 20_000 }).toBeGreaterThan(0).catch(() => undefined);
  await page.waitForTimeout(6000);
}

export type PageResult = { finalUrl: string; path: string; statuses: number[]; consoleErrors: string[] };

export async function loadAllSmokePages(browser: Browser, baseURL: string): Promise<PageResult[]> {
  const results: PageResult[] = [];
  for (const { path, role } of SMOKE_PAGES) {
    const context = await contextFor(browser, baseURL, role);
    const page = await context.newPage();
    const capture = captureImageAssets(page);
    await loadSettled(page, path, capture);
    results.push({
      finalUrl: page.url(),
      path,
      statuses: capture.responses.map((r) => r.status()),
      consoleErrors: capture.consoleErrors,
    });
    await context.close();
  }
  return results;
}
