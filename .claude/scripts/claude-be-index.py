#!/usr/bin/env python3
"""claude-be-index.py — index the LOCAL backend's live API contract into .claude/project.db.

Unlike the FE index (regex over source), the BE index is pulled from the RUNNING monorepo's OpenAPI
specs — each NestJS microservice serves an authoritative spec at :3001/api/v2/<service>/doc-json. So this
only works when the local BE is up (/dev-be-serve). Authoritative > parsed: no guessing routes/DTOs.

Service discovery (no swagger container needed): candidate paths come from FILES in the monorepo checkout —
docker-compose.yml's swagger URLS block (knows path ≠ name, e.g. order-service → /orders), then
dev/services.config.json's enabled services (`x` and `xs` both probed), else a core list — and every
candidate is fetched from the LIVE gateway in parallel; only a 200 with a JSON spec is indexed, so a stale
name in a file can never fabricate a row.

Populates (full refresh each run — the BE catalog is small; nothing is touched when no spec answered):
  be_services(name, endpoints, schemas)
  be_endpoints(service, method, path, operation_id, summary, tags)
  be_schemas(service, name, props)                       -- props = top-level field names, csv
  meta: be_synced_at · be_source · be_service_count · be_endpoint_count
Plus a `contract` VIEW linking FE api_endpoints ↔ be_endpoints (best-effort path-suffix match) so drift
("FE calls a path no BE service serves") is one query away.

  claude-be-index.py --db <path> --port <gateway port> --mono-dir <monorepo checkout>
"""
import argparse, json, os, re, sqlite3, sys, time, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor

BE_SCHEMA = """
-- Defensive: the FE reseed normally creates these, but be-index must work on a fresh db too (the
-- contract view references api_endpoints, and we stamp meta). Same column shapes as claude-reseed.py.
CREATE TABLE IF NOT EXISTS meta(key TEXT PRIMARY KEY, value TEXT);
CREATE TABLE IF NOT EXISTS api_endpoints(method TEXT, path TEXT, service TEXT, file TEXT, line INT);
-- be_* are fully rebuilt every run, AFTER the fetch and in one transaction; DROP so schema changes take
-- effect (CREATE IF NOT EXISTS would keep an old column set). The `contract` view survives.
DROP TABLE IF EXISTS be_services;
DROP TABLE IF EXISTS be_endpoints;
DROP TABLE IF EXISTS be_schemas;
CREATE TABLE be_services(name TEXT PRIMARY KEY, endpoints INT, schemas INT);
CREATE TABLE be_endpoints(service TEXT, method TEXT, path TEXT, operation_id TEXT, summary TEXT, tags TEXT, req_schema TEXT, res_schema TEXT);
CREATE TABLE be_schemas(service TEXT, name TEXT, props TEXT);
CREATE INDEX IF NOT EXISTS ix_be_ep_path ON be_endpoints(path);
CREATE INDEX IF NOT EXISTS ix_be_ep_svc  ON be_endpoints(service);
CREATE INDEX IF NOT EXISTS ix_be_sc_name ON be_schemas(name);
-- FE→BE contract: match a FE http call to a BE endpoint whose path is a suffix of the FE literal
-- (FE paths often start with `${this.baseUrl}` etc; BE paths are absolute like /auth/login). Best-effort:
-- parameterised BE paths ({id}) won't match FE `${id}` calls, so treat MISSES as "review", not proof.
CREATE VIEW IF NOT EXISTS contract AS
  SELECT f.method AS fe_method, f.path AS fe_path, f.service AS fe_service, f.file AS fe_file,
         b.service AS be_service, b.path AS be_path
  FROM api_endpoints f
  LEFT JOIN be_endpoints b
    ON UPPER(f.method) = b.method AND (f.path = b.path OR f.path LIKE '%' || b.path);
"""
METHODS = ("get", "post", "put", "patch", "delete", "head", "options")


CORE = ["auth", "user", "lead", "orders", "cart", "niche", "search", "setting", "partner", "popup", "auto-connect"]


def gateway_up(base):  # any HTTP answer (even 404) = up; refused / timeout = down
    try:
        urllib.request.urlopen(base, timeout=3).close()
        return True
    except urllib.error.HTTPError:
        return True
    except Exception:
        return False


def candidates(mono):
    """(sorted unique candidate paths, the compose-listed subset)."""
    compose, out = set(), []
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
    except Exception:
        pass
    out = out or CORE
    return sorted({c for c in out if re.fullmatch(r"[a-z0-9-]+", c)}), compose


def fetch(url):  # 200 + JSON → spec; anything else → None (a 404 candidate is normal, so stay quiet)
    try:
        with urllib.request.urlopen(url, timeout=8) as r:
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
    ap.add_argument("--mono-dir", required=True)
    a = ap.parse_args()
    base = f"http://localhost:{a.port}/api/v2"
    if not gateway_up(base):
        print(f"be-index: local BE (:{a.port}) is down — bring it up with /dev-be-serve, then re-run.", file=sys.stderr)
        return

    cands, compose = candidates(a.mono_dir)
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
        print(f"be-index: no OpenAPI specs answered on :{a.port} out of {len(cands)} candidate service path(s) (BE up but no /doc-json?)", file=sys.stderr)
        return   # the existing BE layer and its be_synced_at stay as they were
    specs.sort(key=lambda t: t[0])
    print(f"be-index: {len(specs)}/{len(cands)} candidate service path(s) answered — indexing live OpenAPI")

    con = sqlite3.connect(a.db, isolation_level=None); cur = con.cursor()
    cur.executescript("BEGIN;" + BE_SCHEMA)   # drop + rebuild + stamp commit together, or not at all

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

    now = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    for k, v in (("be_synced_at", now), ("be_source", "openapi-live"),
                 ("be_service_count", str(n_svc)), ("be_endpoint_count", str(n_ep))):
        cur.execute("INSERT OR REPLACE INTO meta(key,value) VALUES(?,?)", (k, v))
    cur.execute("COMMIT"); con.close()
    print(f"be-index: {n_svc} service(s) · {n_ep} endpoints indexed from live OpenAPI")


if __name__ == "__main__":
    main()
