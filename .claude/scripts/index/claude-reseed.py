#!/usr/bin/env python3
"""claude-reseed.py — build the FE project index (.claude/project.db).

A SQLite index of the Angular FE's structure so the dev-system agents (scout/planner/impact) can
answer "where does X live / what's its selector / who injects, imports or renders Y / which component
renders URL /a/b / what API endpoints exist" with ONE cheap query instead of many greps + file reads.
Regex/heuristic parser — no TypeScript AST, no node_modules needed. Always a FULL scan (~3s), invoked
by claude-reseed.sh, which decides WHICH tree (origin/main by default) and passes it via --root.
Built into <db>.tmp and swapped in atomically; the BE layer (be_*, built by claude-be-index.py from the
live backend) is carried over.

  claude-reseed.py --db <path> --root <tree> [--sha <head>] [--fe-root <repo>] [--parser <sha>] [--tree <label>]

Edge relations (src → dst):
  injects   a class / store / functional guard / exported fn pulls dst in via inject() or its constructor
  imports   a component's or NgModule's imports/declarations array lists dst
  template  a component's template renders dst: component by tag, directive/attribute component by
            attribute, pipe by `| name`; an unresolved custom tag (third-party, e.g. mat-*) keeps the
            tag itself as dst with dst_kind='tag'
  renders   a route shows dst; src = its full URL ('/leads/my'), or '?/<local path>' when the router
            tree walk can't reach the file
"""
import argparse, json, os, re, sqlite3, time

# ── Regexes ─────────────────────────────────────────────────────────────────────────────────────────
RE_CLASS      = re.compile(r'^[ \t]*export\s+(?:default\s+)?(?:abstract\s+)?class\s+(\w+)', re.M)
RE_DECORATOR  = re.compile(r'@(Component|Injectable|Pipe|Directive|NgModule)\s*\(')
RE_SELECTOR   = re.compile(r"selector\s*:\s*['\"`]([^'\"`]+)['\"`]")
RE_STANDALONE = re.compile(r'standalone\s*:\s*(true|false)')
RE_PROVIDEDIN = re.compile(r"providedIn\s*:\s*['\"]([^'\"]+)['\"]")
RE_PIPENAME   = re.compile(r"\bname\s*:\s*['\"]([^'\"]+)['\"]")
RE_INJECT     = re.compile(r'\binject\s*(?:<[^()]*?>)?\s*\(\s*([A-Za-z_]\w*)\s*[,)<]')      # inject(MatDialogRef<X>) too
RE_CTOR       = re.compile(r'\bconstructor\s*\(')
RE_CTOR_PARAM = re.compile(r'(?:@Inject\(\s*(\w+)\s*\)\s*)?(?:@\w+\(\s*\)\s*)*(?:(?:private|public|protected|readonly|override)\s+)*\w+\s*\??\s*:\s*([A-Za-z_]\w*)')
RE_IFACE      = re.compile(r'^[ \t]*export\s+interface\s+(\w+)', re.M)
RE_ENUM       = re.compile(r'^[ \t]*export\s+(?:const\s+)?enum\s+(\w+)', re.M)
RE_STORE      = re.compile(r'^[ \t]*export\s+const\s+(\w+)\s*=\s*signalStore\s*\(', re.M)
RE_FN_GUARD   = re.compile(r'^[ \t]*export\s+const\s+(\w+)\s*:\s*(CanActivateFn|CanActivateChildFn|CanMatchFn|CanDeactivateFn|ResolveFn|HttpInterceptorFn)\b', re.M)
RE_EXP_FN     = re.compile(r'^[ \t]*export\s+(?:default\s+)?(?:async\s+)?function\s*\*?\s*(\w+)', re.M)
RE_EXP_CONST  = re.compile(r'^[ \t]*export\s+(?:const|let)\s+(\w+)', re.M)
RE_EXP_TYPE   = re.compile(r'^[ \t]*export\s+type\s+(\w+)', re.M)
RE_TOPLEVEL   = re.compile(r'^(?:export\s+(?:default\s+)?)?(?:abstract\s+)?(?:class|const|let|function|async\s+function)\s+(\w+)', re.M)
# any HttpClient-looking member (http / httpClient / _http / apiHttp …); the URL is the first argument —
# a literal, a template string, or an expression like `this.url + '/all'` (resolved by http_rows).
RE_HTTP       = re.compile(r'\.(?:_?http\w*|\w*Http\w*)\.(get|post|put|patch|delete|head|options)\s*(?:<[^()]*?>)?\s*\(')
# ApiService (core/services/api.service.ts) wraps HttpClient: a subclass calls this.get('/x', opts, sub) and the
# base is environment[API_SUB[sub]] — ~80 % of the FE's calls go this way, invisible to RE_HTTP
RE_API_CALL   = re.compile(r'\bthis\.(get|post|put|patch|delete)\s*(?:<[^()]*?>)?\s*\(')
RE_EXTENDS    = re.compile(r'\bclass\s+(\w+)(?:\s*<[^{]*?>)?\s+extends\s+(\w+)')
API_BASE      = 'ApiService'
API_SUB       = {'data': 'dataUrl', 'msg': 'msgUrl', 'export': 'export', 'ds': 'dealSpeed', 'v2': 'baseUrlV2'}
API_SUB_ARG   = {'get': 2, 'delete': 2, 'post': 3, 'put': 3, 'patch': 3}     # index of the `sub` argument
RE_FIELD      = re.compile(r'^[ \t]*(?:(?:private|public|protected|readonly|static|override)\s+)*(\w+)\s*(?::[^=;\n]+)?=\s*([^;]+);', re.M)
RE_THIS_SET   = re.compile(r'\bthis\.(\w+)\s*=\s*([^;=][^;]*);')
RE_MOD_CONST  = re.compile(r'^(?:export\s+)?const\s+(\w+)\s*(?::[^=;\n]+)?=\s*([^;]+);', re.M)
RE_EXP_CONST_VAL = re.compile(r'^export\s+const\s+(\w+)\s*(?::[^=;\n]+)?=\s*([^;]+);', re.M)
EXPORTED_CONSTS = {}   # name → expression of every `export const` in the tree (None = two files disagree); main() fills it
RE_ARRAY_KEY  = re.compile(r'\b(imports|declarations)\s*:\s*\[')
RE_TPL_URL    = re.compile(r"templateUrl\s*:\s*['\"]([^'\"]+)['\"]")
RE_TPL_INLINE = re.compile(r'\btemplate\s*:\s*`')
RE_TAG        = re.compile(r'<([a-z][a-z0-9]*(?:-[a-z0-9]+)+)(?=[\s>/])')      # custom elements (have a dash)
RE_OPEN_TAG   = re.compile(r'<([a-zA-Z][\w-]*)((?:\s+[^\s=>/]+(?:\s*=\s*(?:"[^"]*"|\'[^\']*\'|[^\s>]+))?)*)\s*/?>', re.S)
RE_ATTR       = re.compile(r'\s+([^\s=>/]+)(?:\s*=\s*(?:"([^"]*)"|\'([^\']*)\'|([^\s>]+)))?')
RE_SEL_ATTR   = re.compile(r'\[\s*([\w-]+)\s*(?:=\s*[\'"]?([^\]\'"]*)[\'"]?)?\s*\]')
RE_PIPE_USE   = re.compile(r'(?<![|])\|(?![|])\s*([a-zA-Z_]\w*)')
RE_PATH       = re.compile(r"\bpath\s*:\s*(['\"`])([^'\"`]*)\1")
RE_ROUTE_COMP = re.compile(r'\bcomponent\s*:\s*(\w+)')
RE_LOAD       = re.compile(r"\b(loadComponent|loadChildren)\s*:\s*\(\s*\)\s*=>\s*import\(\s*['\"]([^'\"]+)['\"]\s*\)(?:\s*\.then\(\s*\(?\s*\w+\s*\)?\s*=>\s*\w+\.(\w+))?")
RE_REDIRECT   = re.compile(r"\bredirectTo\s*:")
RE_ROUTE_KEY  = re.compile(r"\b(component|loadComponent|loadChildren|children|redirectTo|pathMatch|canActivate|canActivateChild|canMatch|canDeactivate|resolve|outlet|runGuardsAndResolvers)\s*:")
RE_ROUTER_ROOT = re.compile(r'\bRouterModule\.forRoot\s*\(|\bprovideRouter\s*\(')
RE_FOR_CHILD  = re.compile(r'\bRouterModule\.forChild\s*\(')
RE_ROUTES_ARR = re.compile(r'^[ \t]*(?:export\s+)?const\s+(\w+)\s*(?::\s*Routes\b[^=]*)?=\s*\[', re.M)
RE_REEXPORT   = re.compile(r'export\s*(?:type\s*)?(\*|\{[^}]*\})\s*from\s*[\'"]([^\'"]+)[\'"]')
RE_IMPORT_FROM = re.compile(r'import\s*\{([^}]*)\}\s*from\s*[\'"]([^\'"]+)[\'"]')

SCHEMA = """
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT);
CREATE TABLE files(path TEXT PRIMARY KEY);
CREATE TABLE components(name TEXT, selector TEXT, standalone INT, layer TEXT, file TEXT, line INT);
CREATE TABLE services(name TEXT, provided_in TEXT, layer TEXT, file TEXT, line INT);
CREATE TABLE pipes(name TEXT, pipe_name TEXT, file TEXT, line INT);
CREATE TABLE directives(name TEXT, selector TEXT, file TEXT, line INT);
CREATE TABLE guards(name TEXT, file TEXT, line INT);
CREATE TABLE interceptors(name TEXT, file TEXT, line INT);
CREATE TABLE interfaces(name TEXT, file TEXT, line INT);
CREATE TABLE enums(name TEXT, file TEXT, line INT);
CREATE TABLE stores(name TEXT, file TEXT, line INT);
CREATE TABLE exports(name TEXT, kind TEXT, file TEXT, line INT);
CREATE TABLE routes(path TEXT, full_path TEXT, component TEXT, loader TEXT, lazy INT, file TEXT, line INT, url_glob TEXT);
CREATE TABLE api_endpoints(method TEXT, path TEXT, service TEXT, file TEXT, line INT, raw TEXT, base TEXT, glob TEXT);
CREATE TABLE edges(src TEXT, src_kind TEXT, rel TEXT, dst TEXT, dst_kind TEXT, file TEXT, dst_file TEXT);
CREATE INDEX ix_comp_name ON components(name);
CREATE INDEX ix_comp_sel  ON components(selector);
CREATE INDEX ix_svc_name  ON services(name);
CREATE INDEX ix_edge_dst  ON edges(dst);
CREATE INDEX ix_edge_src  ON edges(src);
CREATE INDEX ix_route_full ON routes(full_path);
CREATE VIRTUAL TABLE symbols_fts USING fts5(name, kind, file);
CREATE VIEW pages AS SELECT * FROM components WHERE layer='pages';
CREATE VIEW symbols AS
  SELECT name, 'component' AS kind, file, line FROM components
  UNION ALL SELECT name, 'service',     file, line FROM services
  UNION ALL SELECT name, 'pipe',        file, line FROM pipes
  UNION ALL SELECT name, 'directive',   file, line FROM directives
  UNION ALL SELECT name, 'guard',       file, line FROM guards
  UNION ALL SELECT name, 'interceptor', file, line FROM interceptors
  UNION ALL SELECT name, 'interface',   file, line FROM interfaces
  UNION ALL SELECT name, 'enum',        file, line FROM enums
  UNION ALL SELECT name, 'store',       file, line FROM stores
  UNION ALL SELECT name, kind,          file, line FROM exports;
"""
KIND_TABLES = {"components": "component", "services": "service", "pipes": "pipe", "directives": "directive",
               "guards": "guard", "interceptors": "interceptor", "interfaces": "interface", "enums": "enum",
               "stores": "store"}
# never real DI targets — a constructor parameter typed with a platform/utility type
NOT_DI = {'ReturnType', 'Record', 'Partial', 'Promise', 'Array', 'Map', 'Set', 'Date', 'Observable', 'Subject',
          'BehaviorSubject', 'ReplaySubject', 'Subscription', 'Signal', 'WritableSignal', 'FormGroup',
          'FormControl', 'FormArray', 'HTMLElement', 'IntersectionObserver', 'MutationObserver', 'ResizeObserver',
          'EventEmitter', 'Function', 'Object', 'String', 'Number', 'Boolean'}


# ── Text helpers ────────────────────────────────────────────────────────────────────────────────────
_TOKEN = re.compile(r"""//[^\n]*|/\*.*?\*/|'(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*"|`(?:\\.|[^`\\])*`""", re.S)


def _blank(s):
    """s with every char but '\n' turned into a space (same as re.sub(r'[^\n]', ' ', s), ~10× cheaper)."""
    if '\n' not in s: return ' ' * len(s)
    return '\n'.join(' ' * len(x) for x in s.split('\n'))


def mask(text):
    """(clean, masked), both offset-identical to `text`.
    clean  = comments blanked (commented-out routes/injects/components are not code).
    masked = comments AND string contents blanked — bracket matching must ignore '{' inside strings."""
    clean, masked, last = [], [], 0
    for m in _TOKEN.finditer(text):
        clean.append(text[last:m.start()]); masked.append(text[last:m.start()])
        tok = m.group(0)
        if tok.startswith('//') or tok.startswith('/*'):
            blank = _blank(tok); clean.append(blank); masked.append(blank)
        else:
            clean.append(tok); masked.append(tok[0] + _blank(tok[1:-1]) + tok[-1])
        last = m.end()
    clean.append(text[last:]); masked.append(text[last:])
    return ''.join(clean), ''.join(masked)


def spans(masked, opener, closer):
    """[(start, end)] of every matched opener…closer pair (end = index of the closer)."""
    out, stack = [], []
    for i, ch in enumerate(masked):
        if ch == opener: stack.append(i)
        elif ch == closer and stack: out.append((stack.pop(), i))
    return sorted(out)


def close_of(masked, start, opener, closer):
    depth = 0
    for i in range(start, len(masked)):
        if masked[i] == opener: depth += 1
        elif masked[i] == closer:
            depth -= 1
            if depth == 0: return i
    return len(masked)


def line_of(text, idx):
    return text.count('\n', 0, idx) + 1


def layer_of(rel):
    m = re.match(r'src/app/([^/]+)/', rel)
    return m.group(1) if m else ''


def classify(rel, name):
    low = rel.lower()
    if name.endswith('Guard') or '/guards/' in low: return 'guard'
    if name.endswith('Interceptor') or '/interceptors/' in low: return 'interceptor'
    return None


def bracket_list(block, mblock, start):
    """Identifiers inside the '[' … ']' whose '[' is at `start` of `block`."""
    return re.findall(r'\b([A-Z]\w+)\b', block[start + 1:close_of(mblock, start, '[', ']')])


def template_of(root, rel, block):
    m = RE_TPL_URL.search(block)
    if m:
        path = os.path.normpath(os.path.join(os.path.dirname(os.path.join(root, rel)), m.group(1)))
        try: return open(path, encoding='utf-8', errors='replace').read()
        except OSError: return ''
    m = RE_TPL_INLINE.search(block)
    if m:
        end = block.find('`', m.end())
        return block[m.end(): end if end > 0 else None]
    return ''


# ── Per-file parse ──────────────────────────────────────────────────────────────────────────────────
def parse_file(root, rel, text):
    clean, masked = mask(text)
    rows = {t: [] for t in list(KIND_TABLES) + ['exports', 'api_endpoints', 'edges']}
    info = {'templates': [], 'routes': [], 'arrays': {}, 'imports': {}, 'module_imports': [], 'reexports': [],
            'root': bool(RE_ROUTER_ROOT.search(clean)), 'for_child': bool(RE_FOR_CHILD.search(clean))}
    layer = layer_of(rel)
    cls_pos = [(m.start(), m.group(1)) for m in RE_CLASS.finditer(clean)]

    def class_after(p):
        for pos, name in cls_pos:
            if pos > p: return pos, name
        return None, None

    decorated = set()
    for m in RE_DECORATOR.finditer(clean):
        kind, p = m.group(1), m.start()
        cpos, name = class_after(p)
        if not name: continue
        block, mblock = clean[p:cpos], masked[p:cpos]
        line = line_of(text, p)
        decorated.add(name)
        if kind == 'Component':
            sm = RE_SELECTOR.search(block)
            st = RE_STANDALONE.search(block)
            standalone = 0 if (st and st.group(1) == 'false') else 1      # Angular ≥19: standalone by default
            rows['components'].append((name, sm.group(1) if sm else '', standalone, layer, rel, line))
            for am in RE_ARRAY_KEY.finditer(mblock):
                if am.group(1) == 'imports':
                    for dep in sorted(set(bracket_list(block, mblock, am.end() - 1))):
                        rows['edges'].append((name, 'component', 'imports', dep, 'symbol', rel))
            info['templates'].append((name, template_of(root, rel, block)))
        elif kind == 'Injectable':
            pin = RE_PROVIDEDIN.search(block)
            rows['services'].append((name, pin.group(1) if pin else '', layer, rel, line))
        elif kind == 'Pipe':
            pn = RE_PIPENAME.search(block)
            rows['pipes'].append((name, pn.group(1) if pn else '', rel, line))
        elif kind == 'Directive':
            sm = RE_SELECTOR.search(block)
            rows['directives'].append((name, sm.group(1) if sm else '', rel, line))
        elif kind == 'NgModule':
            rows['exports'].append((name, 'module', rel, line))
            for am in RE_ARRAY_KEY.finditer(mblock):
                deps = sorted(set(bracket_list(block, mblock, am.end() - 1)))
                info['module_imports'] += deps
                for dep in deps:
                    rows['edges'].append((name, 'module', 'imports', dep, 'symbol', rel))

    for pos, name in cls_pos:                  # class guards/interceptors are usually @Injectable too:
        k = classify(rel, name); ln = line_of(text, pos)   # listed as services AND as their role
        if k == 'guard': rows['guards'].append((name, rel, ln))
        elif k == 'interceptor': rows['interceptors'].append((name, rel, ln))
        elif name not in decorated: rows['exports'].append((name, 'class', rel, ln))

    taken = set()
    for m in RE_FN_GUARD.finditer(clean):
        n, t = m.group(1), m.group(2); ln = line_of(text, m.start()); taken.add(n)
        if t == 'HttpInterceptorFn': rows['interceptors'].append((n, rel, ln))
        elif t == 'ResolveFn': rows['exports'].append((n, 'resolver', rel, ln))
        else: rows['guards'].append((n, rel, ln))
    for m in RE_IFACE.finditer(clean): rows['interfaces'].append((m.group(1), rel, line_of(text, m.start())))
    for m in RE_ENUM.finditer(clean): rows['enums'].append((m.group(1), rel, line_of(text, m.start())))
    for m in RE_STORE.finditer(clean):
        rows['stores'].append((m.group(1), rel, line_of(text, m.start()))); taken.add(m.group(1))
    for rx, kind in ((RE_EXP_FN, 'function'), (RE_EXP_CONST, 'const'), (RE_EXP_TYPE, 'type')):
        for m in rx.finditer(clean):
            if m.group(1) not in taken:
                rows['exports'].append((m.group(1), kind, rel, line_of(text, m.start())))

    # DI edges, attributed to the enclosing TOP-LEVEL declaration (class, store, functional guard,
    # exported fn/const): a store or an `authGuard` injects too, and one file can hold two classes.
    tops = [(m.start(), m.group(1)) for m in RE_TOPLEVEL.finditer(clean)]
    kind_of = {r[0]: k for t, k in KIND_TABLES.items() for r in rows[t]}
    kind_of.update({r[0]: r[1] for r in rows['exports']})

    def owner(p):
        best = None
        for pos, name in tops:
            if pos > p: break
            best = name
        return best

    deps = set()
    for m in RE_INJECT.finditer(clean):
        o = owner(m.start())
        if o: deps.add((o, m.group(1)))
    for m in RE_CTOR.finditer(masked):
        o = owner(m.start())
        if not o: continue
        params = clean[m.end():close_of(masked, m.end() - 1, '(', ')')]
        for pm in RE_CTOR_PARAM.finditer(params):
            d = pm.group(1) or pm.group(2)
            if d[0].isupper(): deps.add((o, d))
    for o, d in sorted(deps):
        if d in NOT_DI or d == o: continue
        rows['edges'].append((o, kind_of.get(o, 'class'), 'injects', d, 'symbol', rel))

    rows['api_endpoints'] += http_rows(text, clean, masked, owner, rel)

    for m in RE_IMPORT_FROM.finditer(clean):
        for nm in re.findall(r'(\w+)(?:\s+as\s+\w+)?', m.group(1)):
            info['imports'][nm] = m.group(2)

    for m in RE_REEXPORT.finditer(clean):                       # barrels: export * / { A } from './x'
        names = None if m.group(1) == '*' else set(re.findall(r'(\w+)(?:\s+as\s+\w+)?', m.group(1)[1:-1]))
        info['reexports'].append((names, m.group(2)))

    parse_routes(text, clean, masked, info)
    return rows, info


# ── HTTP calls: the URL each one hits, as <environment base> + <path> ────────────────────────────────
# A call's URL is rarely a literal: `this.url` / `url` / `${V2}/x` / an ApiService `this.get('/x', …, 'v2')`.
# The expression is resolved inside its file — a local const of the enclosing method, a class field or a
# `this.x =` assignment, a module const — down to `environment.<key>` + literal text. `${expr}` that is not a
# base stays as a parameter. Unresolved (a method parameter, a helper's argument) → base '' and the raw text.
#   path  = the resolved path relative to the base ('/buy_boxes/${id}'), else the raw expression
#   raw   = the first argument as written · base = the environment key ('' = an absolute or unknown URL)
#   glob  = path with every ${…} as {*} (query string dropped) — what `contract` matches BE {param} paths with

def top_split(expr, sep):
    """expr split on `sep` outside strings, templates and brackets"""
    out, depth, cur, i, q = [], 0, [], 0, None
    while i < len(expr):
        c = expr[i]
        if q:
            cur.append(c)
            if c == '\\' and i + 1 < len(expr):
                cur.append(expr[i + 1]); i += 2; continue
            if q == '`' and expr.startswith('${', i):
                j = close_of(expr, i + 1, '{', '}')
                cur.append(expr[i + 1:j + 1]); i = j + 1; continue
            if c == q: q = None
        elif c in '\'"`':
            q = c; cur.append(c)
        elif c in '([{':
            depth += 1; cur.append(c)
        elif c in ')]}':
            depth -= 1; cur.append(c)
        elif c == sep and depth == 0:
            out.append(''.join(cur)); cur = []
        else:
            cur.append(c)
        i += 1
    out.append(''.join(cur))
    return [x.strip() for x in out]


def eval_url(expr, lookup, depth=0, rooted=True):
    """→ (base, path, ok): base an environment key or '', path the text after it; ok = nothing unknown in front
    (and, when `rooted`, the result starts at a base, '/' or 'http' — a later part of a URL need not)"""
    base, path, ok = '', '', True
    expr = re.sub(r'\s+as\s+\w+(?:\[\])?\s*$', '', expr.strip())
    for k, part in enumerate(top_split(expr, '+')):
        first = k == 0 and not base and not path
        if len(part) >= 2 and part[0] in '\'"' and part[-1] == part[0]:
            path += part[1:-1]
        elif len(part) >= 2 and part[0] == '`' and part[-1] == '`':
            body, i = part[1:-1], 0
            while i < len(body):
                if body.startswith('${', i):
                    j = close_of(body, i + 1, '{', '}')
                    inner = body[i + 2:j]
                    head = not base and not path
                    b, pth, good = eval_url(inner, lookup, depth + 1, rooted=head) if depth < 4 else ('', '', False)
                    if good and (b or pth.startswith(('/', 'http'))) and head:
                        base, path = b, pth
                    elif good and not b and pth and not head:
                        path += pth
                    else:
                        if not base and not path:
                            ok = False
                        path += '${' + inner.strip() + '}'
                    i = j + 1
                else:
                    path += body[i]; i += 1
        elif re.fullmatch(r'environment\.(\w+)', part):
            if first: base = part.split('.')[1]
            else: path += '${' + part + '}'
        elif re.fullmatch(r'(?:this\.)?\w+', part) and depth < 4 and lookup(part) is not None:
            b, pth, good = eval_url(lookup(part), lookup, depth + 1, rooted=first)
            if first:
                base, path, ok = b, pth, good
            else:
                path += pth if good and not b else '${' + part + '}'
        else:
            if first: ok = False
            path += '${' + part + '}'
    if rooted and not base and not path.startswith(('/', 'http')):
        ok = False
    return base, path, ok


def http_rows(text, clean, masked, owner, rel):
    rows = []
    classes = []            # (name, extends, body start, body end)
    for m in RE_EXTENDS.finditer(clean):
        b = masked.find('{', m.end())
        if b > 0: classes.append((m.group(1), m.group(2), b, close_of(masked, b, '{', '}')))
    for m in re.finditer(r'\bclass\s+(\w+)', clean):
        if not any(c[0] == m.group(1) for c in classes):
            b = masked.find('{', m.end())
            if b > 0: classes.append((m.group(1), '', b, close_of(masked, b, '{', '}')))
    mod_consts = {m.group(1): m.group(2) for m in RE_MOD_CONST.finditer(clean)}
    imported = ' '.join(m.group(1) for m in RE_IMPORT_FROM.finditer(clean))   # names this file imports

    def class_at(p):
        for c in classes:
            if c[2] < p < c[3]: return c
        return None

    def method_start(c, p):
        """the start of the method body enclosing p (a brace pair directly inside the class body)"""
        i, depth, start = c[2] + 1, 0, c[2]
        while i < p:
            ch = masked[i]
            if ch == '{':
                if depth == 0: start = i
                depth += 1
            elif ch == '}':
                depth -= 1
            i += 1
        return start

    def make_lookup(p):
        c = class_at(p)
        fields = {}
        if c:
            body = clean[c[2]:c[3]]
            for m in RE_FIELD.finditer(body): fields.setdefault(m.group(1), m.group(2))
            for m in RE_THIS_SET.finditer(body): fields.setdefault(m.group(1), m.group(2))
        lo = method_start(c, p) if c else 0
        local = {}
        for m in re.finditer(r'\b(?:const|let|var)\s+(\w+)\s*(?::[^=;\n]+)?=\s*([^;]+);', clean[lo:p]):
            local[m.group(1)] = m.group(2)                                    # the nearest one wins
        def lookup(name):
            if name.startswith('this.'): return fields.get(name[5:])
            if name in local: return local[name]
            if name in mod_consts: return mod_consts[name]
            return EXPORTED_CONSTS.get(name) if re.search(r'\b' + name + r'\b', imported) else None
        return lookup

    def first_args(open_idx):
        end = close_of(masked, open_idx, '(', ')')
        return top_split(clean[open_idx + 1:end], ',')

    def add(method, p, args, base_hint=None):
        if not args or not args[0]: return
        raw = re.sub(r'\s+', ' ', args[0])
        lookup = make_lookup(p)
        if base_hint is not None:
            b, pth, ok = eval_url(raw, lookup)
            if ok and not b and pth.startswith('/'): b = base_hint
            elif ok and not b and pth.startswith('http'): b = ''
            elif not ok: b = ''
        else:
            b, pth, ok = eval_url(raw, lookup)
        path = pth if ok else raw
        # ${x} ⇄ the BE's {x}: a parameter matches a parameter, never a literal segment (/cart/${id} ≠ /cart/summary)
        glob = re.sub(r'\$\{[^}]*\}', '{*}', path.split('?')[0]).replace('[', '[[]') if ok else None
        rows.append((method.upper(), path, owner(p) or '', rel, line_of(text, p), raw, b if ok else '', glob))

    for m in RE_HTTP.finditer(clean):
        c = class_at(m.start())
        if c and c[0] == API_BASE: continue                 # the wrapper itself: its calls are its subclasses'
        add(m.group(1), m.start(), first_args(m.end() - 1))
    for m in RE_API_CALL.finditer(clean):
        c = class_at(m.start())
        if not c or c[1] != API_BASE: continue
        args = first_args(m.end() - 1)
        k = API_SUB_ARG[m.group(1)]
        sub = args[k].strip() if len(args) > k else ''
        if sub in ('', 'null', 'undefined', 'true', 'false') or re.fullmatch(r'\d+', sub):   # getUrl: not a known sub → baseUrl
            hint = 'baseUrl'
        else:
            if re.fullmatch(r'\w+', sub):                                    # a const like REFERRAL_API_V2_SUB
                sub = (make_lookup(m.start())(sub) or '').strip()
            lit = re.fullmatch(r'([\'"`])(\w*)\1', sub)
            hint = API_SUB.get(lit.group(2), 'baseUrl') if lit else ''      # unreadable sub → base unknown, not legacy
        add(m.group(1), m.start(), args, hint)
    return rows


def parse_routes(text, clean, masked, info):
    """Route objects of this file with their LOCAL path chain (enclosing route objects in this file)."""
    for m in RE_ROUTES_ARR.finditer(clean):
        s = m.end() - 1
        info['arrays'][m.group(1)] = (s, close_of(masked, s, '[', ']'))
    found, objs, arrays = [], None, None
    for m in RE_PATH.finditer(clean):
        p = m.start()
        if objs is None:                       # span tables only for the few files that have a `path:`
            objs, arrays = spans(masked, '{', '}'), spans(masked, '[', ']')
        encl = [(s, e) for (s, e) in objs if s < p < e]
        if not encl: continue
        s, e = max(encl)                                               # innermost object holding it
        # the object's own (depth-1) text: nested {…} and […] blanked, so a child route's component, a
        # `data: {…}` block or a sibling never bleeds into this route
        own = list(clean[s:e + 1])
        for (a, b) in objs + arrays:
            if s < a and b < e:
                for i in range(a - s, b - s + 1): own[i] = ' '
        own = ''.join(own)
        if own[p - s] == ' ': continue                                 # `path:` of a nested non-route object
        if not RE_ROUTE_KEY.search(own): continue                      # `{ path: '/', domain }` cookies etc.
        comp = RE_ROUTE_COMP.search(own)
        loads = {lm.group(1): lm for lm in RE_LOAD.finditer(own)}       # a route may carry both kinds
        lc, load = loads.get('loadComponent'), loads.get('loadChildren') or loads.get('loadComponent')
        lazy_comp = lc.group(3) if (lc and lc.group(3)) else ''
        found.append({'s': s, 'e': e, 'path': m.group(2), 'line': line_of(text, p),
                      'component': comp.group(1) if comp else lazy_comp,
                      'lazy': 1 if load else 0,
                      'lc_spec': lc.group(2) if lc else '',
                      'load_kind': load.group(1) if load else '',
                      'load_spec': load.group(2) if load else '',
                      'load_export': (load.group(3) or '') if load else '',
                      'redirect': bool(RE_REDIRECT.search(own))})
    for r in found:
        parents = [q for q in found if q['s'] < r['s'] and r['e'] < q['e']]
        r['parent'] = max(parents, key=lambda q: q['s']) if parents else None
        r['array'] = next((n for n, (a, b) in info['arrays'].items() if a < r['s'] < b), None)
    for r in found:
        chain, q = [], r
        while q: chain.append(q['path']); q = q['parent']
        r['local'] = '/'.join(x for x in reversed(chain) if x)
    info['routes'] = found


# ── Cross-file ──────────────────────────────────────────────────────────────────────────────────────
def load_aliases(root):
    try: raw = open(os.path.join(root, 'tsconfig.json'), encoding='utf-8').read()
    except OSError: return {}, ''
    # string-aware: "@core/*" must not open a /* comment
    raw = re.sub(r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*.*?\*/', lambda m: m.group(0) if m.group(0)[0] == '"' else '', raw, flags=re.S)
    raw = re.sub(r',(\s*[}\]])', r'\1', raw)
    try: co = json.loads(raw).get('compilerOptions', {})
    except ValueError: return {}, ''
    return co.get('paths', {}) or {}, co.get('baseUrl', '') or ''


def make_resolver(root, files):
    paths, base = load_aliases(root)

    def resolve(frm, spec):
        if not spec: return None
        cands = []
        if spec.startswith('.'):
            cands.append(os.path.normpath(os.path.join(os.path.dirname(frm), spec)))
        else:
            for pat, targets in paths.items():
                if pat.endswith('*') and spec.startswith(pat[:-1]):
                    cands += [os.path.normpath(os.path.join(base, t[:-1] + spec[len(pat) - 1:])) for t in targets]
                elif spec == pat:
                    cands += [os.path.normpath(os.path.join(base, t)) for t in targets]
            cands.append(os.path.normpath(os.path.join(base, spec)))
        for c in cands:
            for f in (c + '.ts', os.path.join(c, 'index.ts'), c):
                if f in files: return f
        return None
    return resolve


def compose_routes(parsed, resolve):
    """Walk the router tree from the forRoot/provideRouter files. A route's full URL = the URLs of the
    lazy routes that load its file + its local chain. Routes the walk never reaches → full_path NULL."""
    prefixes = {}                                                      # (file, array|None) → {prefix}

    def module_route_files(f, seen):
        """Routing files a module brings in: itself if it calls forChild, plus eagerly imported local
        modules / routing modules, recursively (their forChild routes join the same level)."""
        if f in seen or f not in parsed: return []
        seen.add(f)
        info = parsed[f][1]
        out = [f] if info['for_child'] and info['routes'] else []
        for nm in info['module_imports']:
            g = resolve(f, info['imports'].get(nm))
            if g and g != f: out += module_route_files(g, seen)
        return out

    queue = [(f, None, '') for f, (_, info) in parsed.items() if info['root'] and info['routes']]
    seen = set()
    while queue:
        item = queue.pop()
        if item in seen: continue
        seen.add(item)
        f, arr, pre = item
        prefixes.setdefault((f, arr), set()).add(pre)
        for r in parsed[f][1]['routes']:
            if (arr and r['array'] != arr) or r['load_kind'] != 'loadChildren': continue
            g = resolve(f, r['load_spec'])
            if not g: continue
            full = '/'.join(x for x in (pre, r['local']) if x)
            if r['load_export'] in parsed[g][1]['arrays']:
                queue.append((g, r['load_export'], full))
            else:
                for h in module_route_files(g, set()):
                    queue.append((h, None, full))
    return prefixes


def selector_parts(sel):
    """[(element|None, [(attr, value|None)])] for each comma-separated part of a selector
    ('button[app-btn]', 'input[type=number]', '[tooltip]', 'app-card')."""
    out = []
    for part in (x.strip() for x in sel.split(',') if x.strip()):
        if ':not(' in part: part = part.split(':not(')[0]
        el = re.match(r'^([a-zA-Z][\w-]*)', part)
        out.append((el.group(1) if el else None, [(a, v or None) for a, v in RE_SEL_ATTR.findall(part)]))
    return out


def tag_attrs(attr_text):
    """{name: static value|None} of one opening tag; binding syntax stripped ([x], (x), [(x)], *x, bind-x)."""
    out = {}
    for m in RE_ATTR.finditer(attr_text):
        raw = m.group(1)
        bound = raw[:1] in '[(*' or raw.startswith('bind-')
        name = re.sub(r'^\[\(|\)\]$|^[\[(*]|[\])]$', '', raw)
        name = re.sub(r'^(attr|class|style)\.', '', name)
        val = None if bound else next((g for g in m.group(2, 3, 4) if g is not None), None)
        out.setdefault(name, val)
    return out


# ── Main ────────────────────────────────────────────────────────────────────────────────────────────
def iter_ts(root):
    for dp, dns, fns in os.walk(os.path.join(root, 'src')):
        dns[:] = [d for d in dns if d not in ('node_modules', '.angular', 'dist')]
        for fn in fns:
            if fn.endswith('.ts') and not fn.endswith(('.spec.ts', '.d.ts')):
                yield os.path.relpath(os.path.join(dp, fn), root)


def contract_view():
    """the `contract` view's SQL — owned by claude-be-index.py (CONTRACT_VIEW), read from there"""
    import importlib.util
    spec = importlib.util.spec_from_file_location('be_index', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'claude-be-index.py'))
    mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod)
    return mod.CONTRACT_VIEW


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--db', required=True); ap.add_argument('--root', required=True)
    ap.add_argument('--sha', default='')
    ap.add_argument('--fe-root', default='')     # the repo the STALE check asks, when --root is a temp export
    ap.add_argument('--parser', default=''); ap.add_argument('--tree', default='')
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    tmp = a.db + '.tmp'
    if os.path.exists(tmp): os.remove(tmp)
    con = sqlite3.connect(tmp); cur = con.cursor()
    cur.executescript(SCHEMA)

    files = sorted(iter_ts(root))
    for rel in files:                          # pre-pass: exported consts, so a URL built from an imported one resolves
        try: t = open(os.path.join(root, rel), encoding='utf-8', errors='replace').read()
        except OSError: continue
        for m in RE_EXP_CONST_VAL.finditer(mask(t)[0]):
            n, v = m.group(1), m.group(2).strip()
            EXPORTED_CONSTS[n] = v if EXPORTED_CONSTS.get(n, v) == v else None
    parsed = {}
    for rel in files:
        try: raw = open(os.path.join(root, rel), 'rb').read()
        except OSError: continue
        rows, info = parse_file(root, rel, raw.decode('utf-8', 'replace'))
        parsed[rel] = (rows, info)
        cur.execute("INSERT INTO files VALUES(?)", (rel,))
        for t, rs in rows.items():
            if rs and t != 'edges': cur.executemany(f"INSERT INTO {t} VALUES({','.join('?' * len(rs[0]))})", rs)
            if t in KIND_TABLES:
                cur.executemany("INSERT INTO symbols_fts VALUES(?,?,?)", [(r[0], KIND_TABLES[t], rel) for r in rs])
        cur.executemany("INSERT INTO symbols_fts VALUES(?,?,?)", [(r[0], r[1], rel) for r in rows['exports']])

    # dst_file: WHICH declaration an edge points at — some component names exist twice, so a name alone
    # is ambiguous. Resolved through the source file's own import of that name (tsconfig aliases
    # included); a name declared once in the app needs no import; third-party symbols stay NULL.
    resolve = make_resolver(root, set(parsed))
    decl = {}
    for f, (rows, _) in parsed.items():
        for t in list(KIND_TABLES) + ['exports']:
            for row in rows[t]: decl.setdefault(row[0], set()).add(f)

    def through_barrels(g, name, depth=0):
        if g in decl.get(name, ()) or depth > 4: return g
        for names, spec in parsed[g][1]['reexports']:
            if names is None or name in names:
                h = resolve(g, spec)
                if h and (h in decl.get(name, ()) or parsed[h][1]['reexports']):
                    h = through_barrels(h, name, depth + 1)
                    if h in decl.get(name, ()): return h
        return g

    def dst_file_of(f, name):
        if f in decl.get(name, ()): return f
        g = resolve(f, parsed[f][1]['imports'].get(name))
        if g: return through_barrels(g, name)
        d = decl.get(name, set())
        return next(iter(d)) if len(d) == 1 else None

    for f, (rows, _) in parsed.items():
        cur.executemany("INSERT INTO edges VALUES(?,?,?,?,?,?,?)", [e + (dst_file_of(f, e[3]),) for e in rows['edges']])

    # Template edges, resolved to NAMES (so `uses X` is one lookup): element selector → component or
    # element directive; attribute selector → directive or attribute-selector component; `| p` → pipe.
    by_tag, attr_sels = {}, []                  # tag → (name, kind); [(el|None, [(attr, val)], name, kind)]
    for rows, _ in parsed.values():
        for kind, table in (('component', 'components'), ('directive', 'directives')):
            for r in rows[table]:
                for el, attrs in selector_parts(r[1]):
                    if attrs: attr_sels.append((el, attrs, (r[0], kind, r[-2])))
                    elif el: by_tag.setdefault(el, []).append((r[0], kind, r[-2]))
    attr_names = {a for _, attrs, _ in attr_sels for a, _ in attrs}
    by_pipe = {r[1]: (r[0], 'pipe', r[2]) for rows, _ in parsed.values() for r in rows['pipes'] if r[1]}
    tedges = set()
    for f, (_, info) in parsed.items():
        for comp, html in info['templates']:
            if not html: continue
            for tag in set(RE_TAG.findall(html)):
                if tag.startswith('ng-'): continue
                cands = by_tag.get(tag) or [(tag, 'tag', None)]
                if len(cands) == 1: name, kind, df = cands[0]
                else:                 # two declarations share a selector: the one this file imports wins
                    hit = [c for c in cands if dst_file_of(f, c[0]) == c[2]]
                    name, kind, df = hit[0] if len(hit) == 1 else (cands[0][0], cands[0][1], None)
                if name != comp: tedges.add((comp, 'component', 'template', name, kind, f, df))
            for om in RE_OPEN_TAG.finditer(html):
                tag, attrs = om.group(1).lower(), tag_attrs(om.group(2))
                if not attr_names & set(attrs): continue
                for el, need, (name, kind, df) in attr_sels:
                    if (el is None or el.lower() == tag) and all(a in attrs and (v is None or attrs[a] == v) for a, v in need):
                        if name != comp: tedges.add((comp, 'component', 'template', name, kind, f, df))
            for pn in set(RE_PIPE_USE.findall(html)) & set(by_pipe):
                tedges.add((comp, 'component', 'template') + by_pipe[pn][:2] + (f, by_pipe[pn][2]))
    cur.executemany("INSERT INTO edges VALUES(?,?,?,?,?,?,?)", sorted(tedges, key=str))

    # Routes: local chains + full URLs from the router-tree walk
    prefixes = compose_routes(parsed, resolve)
    for f, (_, info) in parsed.items():
        for r in info['routes']:
            pres = prefixes.get((f, r['array']), set()) | prefixes.get((f, None), set())
            fulls = sorted('/' + '/'.join(x for x in (p, r['local']) if x) for p in pres) or [None]
            loader = r['load_spec'] + (('#' + r['load_export']) if r['load_export'] else '')
            for full in fulls:
                glob = re.sub(r':[^/]+', '?*', full.replace('[', '[[]')) if full else None   # '/x/:id' matches '/x/42' (+ same segment count, checked by claude-db)
                cur.execute("INSERT INTO routes VALUES(?,?,?,?,?,?,?,?)",
                            (r['path'], full, r['component'], loader, r['lazy'], f, r['line'], glob))
                if r['component'] and not r['redirect']:
                    df = resolve(f, r['lc_spec']) if r['lc_spec'] else dst_file_of(f, r['component'])
                    cur.execute("INSERT INTO edges VALUES(?,?,?,?,?,?,?)",
                                (full or '?/' + r['local'], 'route', 'renders', r['component'], 'component', f, df))

    now = time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())
    n_files = cur.execute("SELECT COUNT(*) FROM files").fetchone()[0]
    n_syms = cur.execute("SELECT COUNT(*) FROM symbols").fetchone()[0]
    meta = [("fe_root", a.fe_root or root), ("fe_head_sha", a.sha), ("synced_at", now),
            ("file_count", str(n_files)), ("symbol_count", str(n_syms))]
    meta += [(k, v) for k, v in (("parser", a.parser), ("tree", a.tree)) if v]
    cur.executemany("INSERT INTO meta VALUES(?,?)", meta)
    con.commit()
    # carry the BE layer (claude-be-index.py builds it from the LIVE backend) over from the old index
    if os.path.exists(a.db):
        cur.execute("ATTACH DATABASE ? AS old", (a.db,))
        old = cur.execute("SELECT type, name, sql FROM old.sqlite_master WHERE sql IS NOT NULL").fetchall()
        for typ, name, sql in old:
            if typ == 'table' and name.startswith('be_'):
                cur.execute(sql); cur.execute(f"INSERT INTO {name} SELECT * FROM old.{name}")
        for typ, name, sql in old:
            if typ == 'index' and name.startswith('ix_be_'):
                cur.execute(sql)
        if any(n == 'be_endpoints' for _, n, _ in old):
            cur.executescript(contract_view())
        cur.execute("INSERT OR REPLACE INTO meta SELECT key, value FROM old.meta WHERE key LIKE 'be!_%' ESCAPE '!'")
        con.commit(); cur.execute("DETACH DATABASE old")
    con.close()
    os.replace(tmp, a.db)                             # atomic swap: a reader never sees a half-built index
    print(f"reseed full: {n_files} file(s) indexed · {n_syms} symbols · sha={a.sha[:8] or '-'}")


if __name__ == '__main__':
    main()
