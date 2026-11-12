#!/usr/bin/env bash
# secrets-read-blocker.sh — PreToolUse(Read|Edit|Write|MultiEdit|NotebookEdit|Grep|Bash + the WebStorm MCP readers)
# guard for credential files. A TEXT judge: best effort against an agent's slip, not a sandbox. Since 2026-11-05 it
# also decodes base64 / hex / escapes / rev, reads a script file the command runs, and expands `find … -exec` /
# a broad path glob against the disk — a name assembled by arbitrary code at runtime still gets past it.
#
# WHY A HOOK AND NOT `permissions.deny: Read(**/.env)`. Under auto mode a `Read()` deny rule makes
# the permission layer prompt on EVERY Bash command it cannot resolve statically — `cd <dir>; grep
# <pattern> <relative-file>` is the classic shape ("a Read() deny rule is configured; only you can
# approve running it anyway"). That prompt fires on ordinary read-only work and cannot be allow-listed
# away. So the Read() deny rules were removed (2026-09-03) and this hook now does their job: same
# protected basenames, exit 2 + stderr so the agent self-corrects, ZERO prompts for everything else.
#
# Protected basenames: .env / .env.<anything> (except .env.example|.env.sample|.env.template),
# .jira-creds, .istl-creds, *.pem, id_rsa, id_ed25519 (their .pub halves are NOT protected),
# .credentials.json, .git-credentials, .netrc, .pgpass.
# Protected home paths (2026-10-16 audit — `Read(//home/ilya/**)` was allow-listed and all four existing
# ones read with rc 0): ~/.aws/credentials, ~/.config/gh/hosts.yml, ~/.docker/config.json (the ECR
# token), ~/.claude/.credentials.json, ~/.npmrc, ~/.kube/config, ~/.gnupg/, ~/.config/github-copilot/,
# and everything in ~/.ssh/ but the .pub halves, known_hosts and config.
# A Bash command is judged word by word, after `NAME=value` assignments the same command makes are
# substituted (`F=.en; cat ${F}v`), with `<` and `>` as delimiters (`base64 <.env`), and a glob word is
# a read of every protected name it can match (`cat .[e]nv`, `.e?v`). `grep -r` into a directory that
# holds a `.env` within three levels reads it too, unless the call excludes `.env*` (grep -r ignores
# .gitignore, unlike the Grep tool).
# Fail-OPEN on parse errors; judges TEXT (+ one bounded directory scan for grep -r), never runs anything.
# Fixtures for both directions live in scripts/health/hooks-contract-test.sh — run it after any edit.
set -uo pipefail

read -r -d '' PY <<'PY'
import sys, os, json, re, fnmatch

HOME = os.environ.get("HOME", "")
SECRET = re.compile(r"(\.env(\.[A-Za-z0-9_.-]+)?|\.envrc|\.jira-creds|\.istl-creds|[A-Za-z0-9_.-]*\.pem|id_rsa|id_ed25519"
                    r"|\.credentials\.json|\.git-credentials|\.netrc|\.pgpass)")
# a template of any .env variant is not a secret: .env.example, .env.local.example (2026-11-05: the latter was blocked)
NOTSECRET = re.compile(r"^\.env(\.[A-Za-z0-9_-]+)*\.(example|sample|template)$")
# the sanctioned loader's internals: naming them in a command is reaching for the values it loads
# (`source _jira-lib.sh; jira_load_creds; echo $JIRA_AUTH` named no file — 2026-11-05 audit)
LOADER = re.compile(r"\b(jira_load_creds|jira_creds_file|_jira_env_val)\b"
                    r"|\$\{?(JIRA_AUTH|JIRA_API_TOKEN|ISTL_[A-Z_]*PASSWORD)\b")
# representative names a glob is tested against: a glob that can match one of them reads a secret
SAMPLES = [".env", ".env.local", ".env.production", ".jira-creds", ".istl-creds", "server.pem", "id_rsa",
           "id_ed25519", ".credentials.json", ".git-credentials", ".netrc", ".pgpass"]
# …unless it also matches an ordinary file: then it is a broad glob (`.*`, `.[!.]*`, a regex like `.*?`
# in a grep or python pattern), not a reach for the secret — 13 such false blocks in a 3000-call replay
INNOCUOUS = [".gitignore", ".bashrc", ".editorconfig", ".eslintrc.json", ".prettierrc", ".npmignore",
             "index.ts", "README.md", "id_map.json", "server.js", "package.json", "app.component.ts"]
HOMEFILES = [".aws/credentials", ".config/gh/hosts.yml", ".docker/config.json", ".claude/.credentials.json",
             ".npmrc", ".kube/config"]
HOMEDIRS = [".gnupg", ".config/github-copilot", ".ssh"]
SSH_FREE = re.compile(r"(\.pub|known_hosts(\.old)?|config|authorized_keys)$")

def secret_base(b):
    return bool(SECRET.fullmatch(b)) and not NOTSECRET.search(b)

def home_secret(p):
    """A path (absolute, ~ or $HOME form) that names a protected file under the home dir."""
    for pre in ("~/", "$HOME/", "${HOME}/"):
        if p.startswith(pre):
            p = os.path.join(HOME, p[len(pre):])
    if not HOME or not p.startswith(HOME + "/"):
        return False
    rel = os.path.normpath(p[len(HOME) + 1:])
    if rel in HOMEFILES:
        return True
    for dd in HOMEDIRS:
        if rel.startswith(dd + "/"):         # the directory itself (`ls ~/.ssh`) is not a read of a file
            return not (dd == ".ssh" and SSH_FREE.search(rel))
    return False

def glob_on_disk(w, cwd):
    """A broad path glob (`.claude/.e*`, `.claude/.*`) that, expanded in the directory it names, really
    reaches a protected file. Only a word with a `/` and an existing directory counts — a bare `.*` is far
    more often a regex than a path (2026-11-05 audit: `cat .claude/.e*` read .env past the INNOCUOUS rule)."""
    d, b = os.path.split(w)
    if not d or not b or b[:1] in ("*", "?", "["):
        return False
    d = os.path.expanduser(d)
    d = d if os.path.isabs(d) else os.path.join(cwd, d)
    try:
        return any(secret_base(n) and fnmatch.fnmatchcase(n, b) for n in os.listdir(d))
    except Exception:
        return False

def glob_hits(w, cwd=""):
    """A glob word that can match a protected name (by basename, or a home path). Only a glob whose
    basename starts with a literal character counts: `*` / `*.ts` match no dotfile in the shell, and a
    leading `[` is a grep character class far more often than a path."""
    if not re.search(r"[*?\[]", w):
        return False
    b = os.path.basename(w) or w
    if b[:1] not in ("*", "?", "[") and any(fnmatch.fnmatchcase(s, b) for s in SAMPLES) \
            and not any(fnmatch.fnmatchcase(s, b) for s in INNOCUOUS):
        return True
    if cwd and glob_on_disk(w, cwd):
        return True
    for pre in ("~/", "$HOME/", "${HOME}/"):
        if w.startswith(pre):
            w = os.path.join(HOME, w[len(pre):])
    if not HOME or not w.startswith(HOME + "/"):
        return False
    return any(fnmatch.fnmatchcase(os.path.join(HOME, h), w) for h in HOMEFILES)

def substitute(text):
    vals = {}
    for m in re.finditer(r"(^|[;&|(\s])(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(\x22[^\x22]*\x22|\x27[^\x27]*\x27|[^\s;&|]*)", text):
        v = m.group(3)
        if v[:1] in "\x22\x27":
            v = v[1:-1]
        if "$(" not in v and "`" not in v:
            vals[m.group(2)] = v
    for k in sorted(vals, key=len, reverse=True):
        text = re.sub(r"\$\{" + k + r"\}|\$" + k + r"(?![A-Za-z0-9_])", lambda _m, v=vals[k]: v, text)
    return text

def env_within(d, depth=3):
    """True when a .env-family file sits in d or up to `depth` levels below (node_modules / .git skipped)."""
    try:
        with os.scandir(d) as it:
            for e in it:
                if e.is_file(follow_symlinks=False) and secret_base(e.name) and e.name.startswith(".env"):
                    return True
                if depth > 0 and e.is_dir(follow_symlinks=False) and e.name not in ("node_modules", ".git", "dist", ".angular"):
                    if env_within(e.path, depth - 1):
                        return True
    except Exception:
        pass
    return False

def words_hit(text):
    """The first word of `text` naming a protected file (same delimiters as the main judge), or None."""
    for w in re.split(r"[\s;&|()=,<>\x22\x27]+", text):
        b = os.path.basename(w.rstrip("/")) or w
        if w and secret_base(b):
            return b
    return None

def secret_within(d, depth=3):
    """True when ANY protected file sits in d or up to `depth` levels below (node_modules / .git skipped)."""
    try:
        with os.scandir(d) as it:
            for e in it:
                if e.is_file(follow_symlinks=False) and secret_base(e.name):
                    return True
                if depth > 0 and e.is_dir(follow_symlinks=False) and e.name not in ("node_modules", ".git", "dist", ".angular"):
                    if secret_within(e.path, depth - 1):
                        return True
    except Exception:
        pass
    return False

def decoded_hit(arg):
    """A name built at runtime from an encoding the text judge cannot read: base64 (`echo LmVudg== | base64 -d`),
    hex (`xxd -r -p`), `\\xNN` / octal escapes (`printf`, `$'…'`), a reversed word (`rev`). 2026-11-05 audit."""
    import base64, binascii
    if re.search(r"base64|openssl", arg):
        for tok in re.findall(r"[A-Za-z0-9+/]{4,}={0,2}", arg):
            try:
                h = words_hit(base64.b64decode(tok + "=" * (-len(tok) % 4), validate=True).decode("utf-8", "ignore"))
            except (binascii.Error, ValueError):
                continue
            if h:
                return h
    if re.search(r"\bxxd\b|fromhex|unhexlify", arg):
        for tok in re.findall(r"\b(?:[0-9a-fA-F]{2}){3,}\b", arg):
            h = words_hit(bytes.fromhex(tok).decode("utf-8", "ignore"))
            if h:
                return h
    if re.search(r"\\x[0-9a-fA-F]{2}|\\[0-7]{3}", arg):
        # `printf "\\x2e"` reaches printf as `\x2e`: any run of backslashes before an escape counts as one
        s = re.sub(r"\\+(x[0-9a-fA-F]{2}|[0-7]{3})", lambda m: "\\" + m.group(1), arg)
        s = re.sub(r"\\x([0-9a-fA-F]{2})", lambda m: chr(int(m.group(1), 16)), s)
        h = words_hit(re.sub(r"\\([0-7]{3})", lambda m: chr(int(m.group(1), 8)), s))
        if h:
            return h
    if re.search(r"\brev\b|\[::-1\]", arg):
        for w in re.split(r"[\s;&|()=,<>\x22\x27]+", arg):
            if w and secret_base(w[::-1]):
                return w[::-1]
    return None

SANCTIONED = ("/.claude/scripts/", "/.claude/hooks/", "/node_modules/")

def script_hit(arg, cwd):
    """A script file the command RUNS that names a protected file: written by Write / an earlier call, then run
    (`bash x.sh`, `python3 x.py`, `./x.sh`, `source x`). The OS's own scripts are the sanctioned readers."""
    paths = re.findall(r"(?:^|[;&|(\s])(?:bash|sh|zsh|python3?|node|perl|ruby|source|\.)\s+(?:-[A-Za-z]+\s+)*([^\s;&|)\x22\x27]+)", arg)
    paths += re.findall(r"(?:^|[;&|(]\s*|\s)(\.{1,2}/[^\s;&|)\x22\x27]+)", arg)
    for p in paths:
        p = os.path.expanduser(p)
        p = p if os.path.isabs(p) else os.path.join(cwd, p)
        rp = os.path.realpath(p)
        if any(s in rp for s in SANCTIONED) or not os.path.isfile(rp):
            continue
        try:
            if os.path.getsize(rp) > 256 * 1024:
                continue
            with open(rp, encoding="utf-8", errors="ignore") as f:
                src = f.read()
            h = words_hit(src) or decoded_hit(src)
        except Exception:
            continue
        if h:
            return "%s (named inside %s, which the command runs)" % (h, os.path.basename(rp))
    return None

def find_hit(seg, cwd):
    """`find <dir> … -exec cat {} +` (or piped to xargs) reads every file it finds: a start dir holding a protected
    file is a read of it, unless a positive -name / -path filter cannot match one."""
    t = seg.split()
    if not t or os.path.basename(t[0]) != "find":
        return None
    starts, i = [], 1
    while i < len(t) and not t[i].startswith(("-", "(", "!")):
        starts.append(t[i]); i += 1
    pos, neg = [], False
    for j in range(i, len(t)):
        if t[j] in ("-not", "!"):
            neg = True; continue
        if t[j] in ("-name", "-iname", "-path", "-ipath") and j + 1 < len(t):
            if not neg:
                pos.append(os.path.basename(t[j + 1]) or t[j + 1])
        neg = False
    if pos and not any(fnmatch.fnmatch(s, p) for p in pos for s in SAMPLES):
        return None
    for s in starts or ["."]:
        p = os.path.expanduser(s)
        p = p if os.path.isabs(p) else os.path.join(cwd, p)
        if os.path.isdir(p) and secret_within(p):
            return "a credential file under " + s + " (find hands it to the command it runs)"
    return None

def main():
    try:
        d = json.load(sys.stdin)
    except Exception:
        return None
    tool = str(d.get("tool_name") or "")
    ti = d.get("tool_input") or {}
    if not isinstance(ti, dict):
        return None
    if tool.startswith("mcp__"):
        # an MCP reader (WebStorm read_file / search_*): every string argument is a potential path or mask
        arg = " ".join(str(v) for v in ti.values() if isinstance(v, str))
    elif tool == "Grep":
        # path AND glob: `Grep {path: <repo>, glob: ".env*"}` reads the files the glob selects
        arg = " ".join(str(ti.get(k) or "") for k in ("path", "glob"))
    else:
        arg = str(ti.get("command") or ti.get("file_path") or ti.get("path") or "")
    if not arg:
        return None
    if tool in ("Read", "Edit", "Write", "MultiEdit", "NotebookEdit"):
        # Edit / Write: overwriting a secret file destroys the person's creds; an Edit's old_string probes it
        b = os.path.basename(arg)
        if secret_base(b) or home_secret(arg):
            return b
        return None
    if tool not in ("Grep", "Bash") and not tool.startswith("mcp__"):
        return None
    if tool == "Grep" and ti.get("glob"):
        # `Grep {path: .claude, glob: ".e*"}` — a broad glob judged against the directory it searches
        base = str(ti.get("path") or d.get("cwd") or os.getcwd())
        if os.path.isdir(base) and glob_on_disk(os.path.join(base, os.path.basename(str(ti["glob"]))), base):
            return str(ti["glob"])
    if tool == "Bash":
        # Prose is not a read. Two shapes NAME a file without opening it: a DATA heredoc body (`cat > note.md
        # <<EOF` / `tee f <<EOF` — a heredoc fed to a shell or interpreter is kept) and the quoted text of
        # `state-log.sh <KEY> line "…"` (the sanctioned state.md writer). Both were real false blocks: a
        # session note and a review-gate note that mentioned `apps/lead-service/.env` (2026-09-14).
        HD = re.compile(r"<<(-?)[ \t]*([\x27\x22]?)([A-Za-z_][A-Za-z0-9_]*)\2")
        EXEC = re.compile(r"\|\s*(sudo\s+)?(bash|sh|zsh|python3?|node|perl|ruby)\b")
        out, lines, i, kept = [], arg.split("\n"), 0, []
        while i < len(lines):
            ln = lines[i]; out.append(ln); i += 1
            m = HD.search(ln)
            if not m:
                continue
            seg = re.split(r"\$\(|;|&&|\|\||\(", ln[:m.start()])[-1].strip()
            if re.match(r"(cat|tee)\b", seg) and not EXEC.search(ln):
                term, dash, j = m.group(3), m.group(1) == "-", i
                while i < len(lines) and (lines[i].lstrip("\t") if dash else lines[i]) != term:
                    i += 1
                # the file this heredoc writes (`cat > x.sh <<EOF`, `tee x.sh <<EOF`): run later in the SAME
                # command, its body is code, not prose (2026-11-05 audit) — kept for the judge below
                tgt = re.search(r"(?:>>?\s*|tee\s+(?:-a\s+)?)([^\s;&|<>]+)", seg + " " + ln[m.end():])
                if tgt:
                    kept.append((os.path.basename(tgt.group(1)), lines[j:i]))
                i += 1
        rest = "\n".join(out)
        for name, body in kept:
            if re.search(r"(?:bash|sh|zsh|python3?|node|perl|ruby|source|\.|chmod\s+\S+)\s+(?:-\S+\s+)*\S*" + re.escape(name)
                         + r"\b|\./" + re.escape(name) + r"\b", rest):
                out.extend(body)
        arg = "\n".join(out)
        cwd_b = str(d.get("cwd") or os.getcwd())
        h = decoded_hit(arg) or script_hit(arg, cwd_b)
        if h:
            return h
        for seg in re.split(r"[;&]+|\|\|", arg):
            if re.search(r"-exec(dir)?\b|-ok(dir)?\b|\|\s*xargs\b", seg):
                h = find_hit(seg.split("|")[0], cwd_b)
                if h:
                    return h
        # `jq -r .env file.json`: the jq FILTER is a path into JSON, never a file (a known false block until 2026-11-05)
        arg = re.sub(r"(\bjq(?:\s+-{1,2}[A-Za-z-]+)*\s+)(\x27[^\x27]*\x27|\x22[^\x22]*\x22|\S+)", r"\1JQFILTER", arg)
        # …but a double-quoted note that runs a command (`"$(cat .env)"`, backticks) is judged like any command
        arg = re.sub(r"(state-log\.sh\s+\S+\s+line\s+)(\x22(?:[^\x22\\]|\\.)*\x22|\x27[^\x27]*\x27)",
                     lambda m: m.group(0) if re.search(r"\$\(|`", m.group(2)) and m.group(2)[0] == "\x22"
                     else m.group(1) + "\x22\x22", arg)
        # only with the lib sourced in the same command: a `grep -n jira_load_creds scripts/` is reading code
        if re.search(r"(^|[\s;&|(\x22\x27])(source|\.)\s+\S*_jira-lib\.sh", arg) and LOADER.search(arg):
            return "the Jira creds loader (jira_load_creds / $JIRA_AUTH) — run the scripts, never their internals"
        arg = arg + " ; " + substitute(arg)
    # Dequote so `cat ".env"` is still seen; then take every path-looking word. A word is delimited by
    # whitespace / ; & | ( ) = , < > so `FOO=.env`, `(cat .env)`, `base64 <.env` and
    # `os.path.join("/x/.claude", ".jira-creds")` all count, while `process.env` (no delimiter before
    # `.env`) does not. An MCP reader's arguments (pathInProject, fileMask, query) are judged the same way.
    deq = arg.replace("\x22", " ").replace("\x27", " ")
    # the shell also JOINS quoted pieces and drops a backslash: `.e""nv`, `.e''nv`, `.en\v` are all `.env`
    # (2026-11-05 audit) — so the words are taken from both readings
    if tool == "Bash":
        deq = deq + " ; " + re.sub(r"\x22\x22|\x27\x27|\\(?=[A-Za-z0-9._-])", "", arg).replace("\x22", " ").replace("\x27", " ")
    # an exclusion names the file to keep OUT: `grep -r --exclude=.env*` is the safe form, never a read
    deq = re.sub(r"--exclude(-dir)?=\S+", " ", deq)
    words = [w for w in re.split(r"[\s;&|()=,<>]+", deq) if w]
    cwd0 = str(d.get("cwd") or os.getcwd())
    aws, gh = ".aws" in deq, "gh" in deq
    for w in words:
        b = os.path.basename(w.rstrip("/")) or w
        if secret_base(b) or home_secret(w) or (aws and b == "credentials") or (gh and b == "hosts.yml"):
            return b
        # A glob that can only resolve to protected files is a read of them: `.env*`, `--include=.env*`,
        # `.jira-cred?`, `.[e]nv`, `id_rsa*` (the shell or the tool expands it after we have judged the text).
        if glob_hits(w, cwd0 if tool == "Bash" else ""):
            return w
    if tool == "Bash":
        # grep -r / -R into a tree that holds a .env reads it (grep ignores .gitignore); an --exclude of
        # .env* or an --include narrowing the files settles it
        cwd = str(d.get("cwd") or os.getcwd())
        for seg in re.split(r"[;&|]+", deq):
            t = seg.split()
            # a `cd <dir>` moves the directory the later segments run in
            if len(t) == 2 and t[0] == "cd":
                cwd = os.path.normpath(os.path.join(cwd, os.path.expanduser(t[1])))
                continue
            if not t or os.path.basename(t[0]) not in ("grep", "egrep", "fgrep", "rg"):
                continue
            # rg skips gitignored files unless told not to (-u / -uu / --no-ignore / --hidden reach .env)
            rec = r"-u+|--no-ignore\S*|--hidden" if os.path.basename(t[0]) == "rg" \
                else r"-[a-zA-Z]*[rR][a-zA-Z]*|--recursive|--dereference-recursive"
            if not any(re.fullmatch(rec, x) for x in t[1:]):
                continue
            if any(x.startswith("--include") for x in t[1:]) or re.search(r"--exclude=(\.env|\.e|\*)", arg):
                continue
            for x in t[2:]:
                if x.startswith("-"):
                    continue
                p = x if os.path.isabs(x) else os.path.join(cwd, x)
                if os.path.isdir(p) and env_within(p):
                    return "a .env under " + x + " (grep -r reads it; add --exclude=.env*)"
    return None

try:
    hit = main()
except Exception:
    hit = None          # fail-OPEN: a judge that crashes never bricks the session
if hit:
    sys.stderr.write("secrets-read-blocker: refused — the call names a protected credential file (%s).\n"
                     "These files are user-owned and never read by an agent; ask the user for the value you need instead.\n" % hit)
    sys.exit(2)
sys.exit(0)
PY

command -v python3 >/dev/null 2>&1 || exit 0
exec python3 -I -S -c "$PY"
