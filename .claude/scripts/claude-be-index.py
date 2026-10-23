#!/usr/bin/env python3
"""claude-be-index.py — index the backend's live API contract into .claude/project.db.

Unlike the FE index (regex over source), the BE index is pulled from a RUNNING monorepo's OpenAPI
specs — each NestJS microservice serves an authoritative spec at <gateway>/api/v2/<service>/doc-json: the
local :3001 (/dev-be-serve) or, with --base, remote dev (claude-be-index.sh picks). Authoritative > parsed.

Service discovery (no swagger container needed): candidate paths come from FILES in the monorepo checkout —
docker-compose.yml's swagger URLS block (knows path ≠ name, e.g. order-service → /orders), then
dev/services.config.json's enabled services (`x` and `xs` both probed), else a core list — and every
candidate is fetched from the LIVE gateway in parallel; only a 200 with a JSON spec is indexed, so a stale
name in a file can never fabricate a row.

Populates (per-service refresh; nothing is touched when no spec answered):
  be_services(name, endpoints, schemas)
  be_endpoints(service, method, path, operation_id, summary, tags, req_schema, res_schema)
  be_schemas(service, name, props)                       -- props = top-level field names, csv
  meta: be_synced_at · be_source · be_service_count · be_endpoint_count · be_stale_services

A COMPOSE-LISTED service whose OpenAPI did not answer is warned about BY NAME and its previous rows are
KEPT, listed in meta be_stale_services (2026-10-06). It used to be a silent "N/M candidate paths answered"
plus a drop-and-rebuild: one crashed container (auto-connect-service, Exited 1) erased that service from
the index, so `be-endpoints` / `contract` reported its endpoints as missing — drift that wasn't real.
Every other service is replaced by what answered now; a service no longer compose-listed is dropped.
The be_* tables are only dropped when their column set changed (then nothing can be kept, and it says so).
Plus the `contract` VIEW (CONTRACT_VIEW below) linking FE api_endpoints ↔ be_endpoints, so drift ("FE calls a
v2 path no BE service serves") is one query away.

  claude-be-index.py --db <path> [--port <local gateway port> | --base <…/api/v2 URL>] --mono-dir <monorepo checkout>
"""
import argparse, json, os, re, sqlite3, sys, time, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor

BE_SCHEMA = """
-- Defensive: the FE reseed normally creates these, but be-index must work on a fresh db too (the
-- contract view references api_endpoints, and we stamp meta). Same column shapes as claude-reseed.py.
CREATE TABLE IF NOT EXISTS meta(key TEXT PRIMARY KEY, value TEXT);
CREATE TABLE IF NOT EXISTS api_endpoints(method TEXT, path TEXT, service TEXT, file TEXT, line INT, raw TEXT, base TEXT, glob TEXT);
-- be_* are refreshed per service AFTER the fetch, in one transaction (main() deletes the rows it replaces).
-- A changed column set is handled by BE_DROP below, not here. The `contract` view survives either way.
CREATE TABLE IF NOT EXISTS be_services(name TEXT PRIMARY KEY, endpoints INT, schemas INT);
CREATE TABLE IF NOT EXISTS be_endpoints(service TEXT, method TEXT, path TEXT, operation_id TEXT, summary TEXT, tags TEXT, req_schema TEXT, res_schema TEXT);
CREATE TABLE IF NOT EXISTS be_schemas(service TEXT, name TEXT, props TEXT);
CREATE INDEX IF NOT EXISTS ix_be_ep_path ON be_endpoints(path);
CREATE INDEX IF NOT EXISTS ix_be_ep_svc  ON be_endpoints(service);
CREATE INDEX IF NOT EXISTS ix_be_sc_name ON be_schemas(name);
"""
# FE→BE contract — ONE definition, also used by claude-reseed.py when it carries the BE layer over. The FE side
# is resolved by claude-reseed.py (api_endpoints.base + path relative to it, glob = path with ${…} as *); the BE
# side is the v2 gateway's OpenAPI (paths like /user/profile/{id}, relative to /api/v2). So: a call on
# environment.baseUrlV2 matches by path or glob ({id} ⇄ ${id}); a legacy call (baseUrl, dataUrl …) never pairs
# with a v2 endpoint — the legacy BE has no OpenAPI here, its calls are «no pair» by design, not drift.
CONTRACT_VIEW = """
DROP VIEW IF EXISTS contract;
CREATE VIEW contract AS
  SELECT f.method AS fe_method, f.path AS fe_path, f.base AS fe_base, f.service AS fe_service, f.file AS fe_file,
         f.line AS fe_line, b.service AS be_service, b.path AS be_path
  FROM api_endpoints f
  LEFT JOIN be_endpoints b
    ON UPPER(f.method) = b.method AND f.base = 'baseUrlV2'
   AND (b.path = f.path OR (b.path GLOB f.glob     -- GLOB's * crosses '/': the segment counts must agree too
        AND length(b.path) - length(replace(b.path, '/', '')) = length(f.glob) - length(replace(f.glob, '/', ''))));
"""
METHODS = ("get", "post", "put", "patch", "delete", "head", "options")
# The column sets BE_SCHEMA creates. An existing table with a different set is dropped (rows can't be
# carried across a shape change) — the old blanket DROP made every run a full rebuild for this reason.
BE_COLS = {
    "be_services": ["name", "endpoints", "schemas"],
    "be_endpoints": ["service", "method", "path", "operation_id", "summary", "tags", "req_schema", "res_schema"],
    "be_schemas": ["service", "name", "props"],
}


CORE = ["auth", "user", "lead", "orders", "cart", "niche", "search", "setting", "partner", "popup", "auto-connect"]


# remote dev sits behind Cloudflare, which answers Python-urllib's default User-Agent with 403
UA = {"User-Agent": "istl-be-index/1"}


def gateway_up(base):  # any HTTP answer (even 404) = up; refused / timeout = down
    try:
        urllib.request.urlopen(urllib.request.Request(base, headers=UA), timeout=3).close()
        return True
    except urllib.error.HTTPError:
        return True
    except Exception:
        return False


def candidates(mono):
    """(sorted unique candidate paths, the compose-listed subset, compose paths disabled in services.config.json)."""
    compose, out, disabled = set(), [], set()
    try:
        txt = open(os.path.join(mono, "docker-compose.yml"), encoding="utf-8", errors="replace").read()
        compose = set(re.findall(r"/api/v2/([a-z0-9-]+)/doc-json", txt))
        out += sorted(compose)
    except OSError:
        pass
    try:  # JSON-parsed, not regexed, so a reformat can't silently empty the list; falsy mode = not started
        cfg = json.load(open(os.path.join(mono, "dev", "services.config.json")))
        for name, mode in (cfg.get("services") or {}).items():
            base = re.sub(r"-service$", "", name)
            if mode and base != "api-gateway":
                out += [base, base + "s"]
            elif not mode:
                disabled |= {base, base + "s"}
    except Exception:
        pass
    out = out or CORE
    return sorted({c for c in out if re.fullmatch(r"[a-z0-9-]+", c)}), compose, disabled & compose


def fetch(url):  # 200 + JSON → spec; anything else → None (a 404 candidate is normal, so stay quiet)
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=8) as r:
            if r.status != 200:
                return None
            return json.loads(r.read().decode("utf-8", "replace"))
    except urllib.error.HTTPError:
        return None
    except Exception as e:
        print(f"  ! {url}: {e}", file=sys.stderr)
        return None


def svc_name(url):  # .../api/v2/<name>/doc-json → <name>
    parts = [p for p in url.split("/") if p]
    return parts[-2] if len(parts) >= 2 else url


def ref_name(s):  # schema node → DTO name (arrays → "Dto[]"), else primitive type, else ""
    if not isinstance(s, dict):
        return ""
    r = s.get("$ref")
    if r:
        return r.split("/")[-1]
    items = s.get("items")
    if isinstance(items, dict):
        ir = items.get("$ref")
        if ir:
            return ir.split("/")[-1] + "[]"
    return s.get("type", "")


def op_req(op):  # request body DTO name for an operation
    for ct, c in ((op.get("requestBody") or {}).get("content") or {}).items():
        n = ref_name(c.get("schema") or {})
        if n:
            return n
    return ""


def op_res(op):  # response DTO name — prefer 200/201/default, else any 2xx with a schema
    resp = op.get("responses") or {}
    order = ["200", "201", "default"] + [k for k in resp if str(k).startswith("2")]
    for code in order:
        r = resp.get(code)
        if not r:
            continue
        for ct, c in (r.get("content") or {}).items():
            n = ref_name(c.get("schema") or {})
            if n:
                return n
    return ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--db", required=True)
    ap.add_argument("--port", default="3001")
    ap.add_argument("--base", default="")   # a full …/api/v2 URL (remote dev) instead of the local gateway
    ap.add_argument("--mono-dir", required=True)
    a = ap.parse_args()
    base = a.base.rstrip("/") or f"http://localhost:{a.port}/api/v2"
    where = base if a.base else f":{a.port}"
    if not gateway_up(base):
        print(f"be-index: {where} does not answer — the local BE: /dev-be-serve · remote dev: WARP on? — then re-run.", file=sys.stderr)
        return

    cands, compose, disabled = candidates(a.mono_dir)
    urls = [f"{base}/{c}/doc-json" for c in cands]
    with ThreadPoolExecutor(max_workers=16) as ex:
        got = [(c, u, s) for c, u, s in zip(cands, urls, ex.map(fetch, urls)) if s]
    # `x` and `xs` may both answer with the same spec: index it once, under the compose-listed (else shorter) name
    seen, specs = {}, []
    for c, u, s in sorted(got, key=lambda t: (t[0] not in compose, len(t[0]), t[0])):
        k = json.dumps(s, sort_keys=True)
        if k not in seen:
            seen[k] = c; specs.append((u, s))
    if not specs:
        print(f"be-index: no OpenAPI specs answered on {where} out of {len(cands)} candidate service path(s) (BE up but no /doc-json?)", file=sys.stderr)
        return   # the existing BE layer and its be_synced_at stay as they were
    specs.sort(key=lambda t: t[0])
    print(f"be-index: {len(specs)}/{len(cands)} candidate service path(s) answered — indexing live OpenAPI", flush=True)
    answered = {svc_name(u) for u, _ in specs}

    con = sqlite3.connect(a.db, isolation_level=None); cur = con.cursor()
    reshaped = []   # read before BEGIN: the wrapper's project-db flock keeps the shape from moving under us
    for tbl, cols in BE_COLS.items():
        have = [r[1] for r in cur.execute(f"PRAGMA table_info({tbl})")]
        if have and have != cols:
            reshaped.append(tbl)
    if reshaped:
        print(f"be-index: ⚠ {', '.join(reshaped)} changed shape — dropped and rebuilt; no earlier rows could be kept", file=sys.stderr)
    # BEGIN inside the script (executescript commits a pending transaction first): schema + per-service
    # replace + stamp commit together, or not at all
    # an index built before raw / base / glob existed: add them (empty) so the view compiles; the next reseed fills them
    fe_cols = [r[1] for r in cur.execute("PRAGMA table_info(api_endpoints)")]
    add_cols = "".join(f"ALTER TABLE api_endpoints ADD COLUMN {c} TEXT;" for c in ("raw", "base", "glob") if fe_cols and c not in fe_cols)
    if add_cols:
        print("be-index: ⚠ api_endpoints predates the URL resolver — run claude-reseed.sh for FE↔BE pairs", file=sys.stderr)
    cur.executescript("BEGIN;" + "".join(f"DROP TABLE {t};" for t in reshaped) + add_cols + BE_SCHEMA + CONTRACT_VIEW)

    # Compose-listed services that did not answer (neither `x` nor `xs`): name each one, keep its rows.
    prev = {r[0]: r[1] for r in cur.execute("SELECT name, endpoints FROM be_services")}
    keep, stale_msgs = set(), []
    for c in sorted(compose):
        if {c, c + "s", re.sub(r"s$", "", c)} & answered:
            continue
        why = "disabled in dev/services.config.json" if c in disabled else "enabled — container down or crashed?"
        if c in prev:
            keep.add(c)
            stale_msgs.append(f"  ⚠ {c}: OpenAPI did not answer ({why}) — kept its {prev[c]} earlier endpoint row(s), marked stale")
        else:
            stale_msgs.append(f"  ⚠ {c}: OpenAPI did not answer ({why}) — no earlier rows to keep, not in the index")
    if stale_msgs:
        print(f"be-index: {len(stale_msgs)} compose-listed service(s) without a live spec on {where}:", file=sys.stderr)
        for m in stale_msgs:
            print(m, file=sys.stderr)
    # Replace everything that is not a kept stale service (answered ones are re-inserted below).
    marks = ",".join("?" * len(keep))
    for tbl, col in (("be_endpoints", "service"), ("be_schemas", "service"), ("be_services", "name")):
        if keep:
            cur.execute(f"DELETE FROM {tbl} WHERE {col} NOT IN ({marks})", sorted(keep))
        else:
            cur.execute(f"DELETE FROM {tbl}")

    n_svc = n_ep = 0
    for url, spec in specs:
        svc = svc_name(url)
        paths = spec.get("paths", {}) or {}
        schemas = (spec.get("components", {}) or {}).get("schemas", {}) or {}
        ep_rows = []
        for path, ops in paths.items():
            if not isinstance(ops, dict):
                continue
            for m, op in ops.items():
                if m.lower() not in METHODS or not isinstance(op, dict):
                    continue
                ep_rows.append((svc, m.upper(), path, op.get("operationId", "") or "",
                                (op.get("summary") or "").strip(),
                                ",".join(op.get("tags", []) or []),
                                op_req(op), op_res(op)))
        sc_rows = []
        for name, sc in schemas.items():
            props = ",".join((sc.get("properties", {}) or {}).keys()) if isinstance(sc, dict) else ""
            sc_rows.append((svc, name, props))
        if ep_rows:
            cur.executemany("INSERT INTO be_endpoints VALUES(?,?,?,?,?,?,?,?)", ep_rows)
        if sc_rows:
            cur.executemany("INSERT INTO be_schemas VALUES(?,?,?)", sc_rows)
        cur.execute("INSERT OR REPLACE INTO be_services VALUES(?,?,?)", (svc, len(ep_rows), len(sc_rows)))
        n_svc += 1; n_ep += len(ep_rows)

    n_keep_ep = cur.execute(f"SELECT COUNT(*) FROM be_endpoints WHERE service IN ({marks})", sorted(keep)).fetchone()[0] if keep else 0
    now = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    for k, v in (("be_synced_at", now), ("be_source", f"openapi-live {where}"),
                 ("be_service_count", str(n_svc + len(keep))), ("be_endpoint_count", str(n_ep + n_keep_ep)),
                 ("be_stale_services", ",".join(sorted(keep)))):
        cur.execute("INSERT OR REPLACE INTO meta(key,value) VALUES(?,?)", (k, v))
    cur.execute("COMMIT"); con.close()
    stale = f" + {len(keep)} stale kept ({', '.join(sorted(keep))} · {n_keep_ep} endpoints)" if keep else ""
    print(f"be-index: {n_svc} service(s) · {n_ep} endpoints indexed from live OpenAPI{stale}")


if __name__ == "__main__":
    main()
