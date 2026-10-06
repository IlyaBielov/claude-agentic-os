import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';

const HERE = dirname(fileURLToPath(import.meta.url));

/**
 * The dev test accounts (`.claude/rules/dev-db.md`). NEVER a real customer.
 * Passwords never live here: `scripts/e2e.sh` sources `.claude/.istl-creds` and
 * exports them as E2E_PW_<ROLE> / E2E_PW_DEFAULT for this process only.
 */
export const ROLES = {
  wholesaler: 'ilya-wholesaler@ispeedtolead.com',
  admin: 'ilya-admin@ispeedtolead.com',
  'company-owner': 'ilya-company-owner@ispeedtolead.com',
  'company-user': 'ilya-company-user@ispeedtolead.com',
  buyer: 'ilya-buyer@ispeedtolead.com',
} as const;

export type Role = keyof typeof ROLES;

export function emailFor(role: Role): string {
  return process.env[`E2E_EMAIL_${envKey(role)}`] ?? ROLES[role];
}

export function passwordFor(role: Role): string {
  const pw = process.env[`E2E_PW_${envKey(role)}`] ?? process.env.E2E_PW_DEFAULT;
  if (!pw) {
    throw new Error(
      `No password for role "${role}". Run the suite through scripts/e2e.sh (it reads .claude/.istl-creds); ` +
        'check what it expects with `bash .claude/scripts/e2e.sh doctor`.',
    );
  }
  return pw;
}

/**
 * Where a role's logged-in browser state is cached between runs.
 *
 * Keyed by ORIGIN, not just by role. localStorage — where this app keeps its auth token — is
 * per-origin, and every worktree serves on its own port, so a session captured on :4201 restores
 * into a :4204 browser as an empty store: the app is simply logged out, bounces to the signup
 * screen mid-test, and the run reads like an FE regression. One cache per origin, and a run can
 * only ever reuse a session that belongs to the serve it is actually driving. (ISTL-7542, 2026-09-01.)
 */
export function statePath(role: Role): string {
  return resolve(HERE, '..', '.state', originSlug(), `${role}.json`);
}

/** `http://localhost:4204` -> `localhost-4204`; a filesystem-safe identity for the serve under test. */
function originSlug(): string {
  const raw = process.env.E2E_BASE_URL;
  if (!raw) return 'unknown-origin';
  try {
    const { hostname, port } = new URL(raw);
    return `${hostname}-${port || 'default'}`;
  } catch {
    return raw.replace(/[^a-zA-Z0-9]+/g, '-');
  }
}

function envKey(role: Role): string {
  return role.toUpperCase().replace(/-/g, '_');
}
