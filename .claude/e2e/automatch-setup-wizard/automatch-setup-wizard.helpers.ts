import type { Page, Request } from '@playwright/test';

export const API = process.env.E2E_API_URL ?? 'http://localhost:3000';
export const ACTIVE_PROGRAM_ERROR =
  "Select at least one state or ZIP code — this program is active and can't receive leads without a target area.";
const CATEGORIES = '6245899b564ab4284800b3d5,624589a9564ab4284800b3d7';

export type ProgramRow = {
  _id: string;
  name: string;
  active: boolean;
  states: string[];
  counties: unknown[];
  zips: string[];
};

async function authHeaders(page: Page) {
  const token = await page.evaluate(() => localStorage.getItem('stl-auth-token') ?? '');
  return { authorization: `Bearer ${token.replace(/^"|"$/g, '')}` };
}

/** The signed-in user's programs, read straight from the API (the same call the list makes). */
export async function listPrograms(page: Page): Promise<ProgramRow[]> {
  const res = await page.request.get(`${API}/api/subscriptions/user-list?page=1&limit=100&categories=${CATEGORIES}`, {
    headers: await authHeaders(page),
  });
  return (await res.json()).docs as ProgramRow[];
}

export async function programByName(page: Page, name: string): Promise<ProgramRow> {
  const found = (await listPrograms(page)).find((p) => p.name === name);
  if (!found) throw new Error(`program "${name}" not found on this account`);
  return found;
}

/** Writes to a subscription / saved filter through the app's own API, as the signed-in user. */
export async function api(page: Page, method: 'get' | 'post' | 'patch' | 'delete', path: string, data?: unknown) {
  return page.request[method](`${API}/api${path}`, { headers: await authHeaders(page), data });
}

/** Collects every write the app sends for one subscription. */
export function watchWrites(page: Page, id: string) {
  const writes: Request[] = [];
  page.on('request', (r) => {
    if (['PUT', 'PATCH'].includes(r.method()) && r.url().includes(`/api/subscriptions/${id}`)) writes.push(r);
  });
  return writes;
}

export const targetAreaUrl = (id: string) => `/auto-match/${id}?step=target-area&edit=true`;

/** The wizard shows counties as checkboxes whose input is covered by a styled box — click the label. */
export const countyLabel = (page: Page, name: string) => page.locator('label').filter({ hasText: new RegExp(`^\\s*${name}\\s*$`) });
