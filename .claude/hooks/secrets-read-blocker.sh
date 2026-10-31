#!/usr/bin/env bash
# secrets-read-blocker.sh — PreToolUse(Read|Grep|Bash + the WebStorm MCP readers) guard for credential files.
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
SECRET = re.compile(r"(\.env(\.[A-Za-z0-9_.-]+)?|\.jira-creds|\.istl-creds|[A-Za-z0-9_.-]*\.pem|id_rsa|id_ed25519"
                    r"|\.credentials\.json|\.git-credentials|\.netrc|\.pgpass)")
NOTSECRET = re.compile(r"\.env\.(example|sample|template)$")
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

def glob_hits(w):
    """A glob word that can match a protected name (by basename, or a home path). Only a glob whose
    basename starts with a literal character counts: `*` / `*.ts` match no dotfile in the shell, and a
    leading `[` is a grep character class far more often than a path."""
    if not re.search(r"[*?\[]", w):
        return False
    b = os.path.basename(w) or w
    if b[:1] not in ("*", "?", "[") and any(fnmatch.fnmatchcase(s, b) for s in SAMPLES) \
            and not any(fnmatch.fnmatchcase(s, b) for s in INNOCUOUS):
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
    if tool == "Read":
        b = os.path.basename(arg)
        if secret_base(b) or home_secret(arg):
            return b
        return None
    if tool not in ("Grep", "Bash") and not tool.startswith("mcp__"):
        return None
    if tool == "Bash":
        # Prose is not a read. Two shapes NAME a file without opening it: a DATA heredoc body (`cat > note.md
        # <<EOF` / `tee f <<EOF` — a heredoc fed to a shell or interpreter is kept) and the quoted text of
        # `state-log.sh <KEY> line "…"` (the sanctioned state.md writer). Both were real false blocks: a
        # session note and a review-gate note that mentioned `apps/lead-service/.env` (2026-09-14).
        HD = re.compile(r"<<(-?)[ \t]*([\x27\x22]?)([A-Za-z_][A-Za-z0-9_]*)\2")
        EXEC = re.compile(r"\|\s*(sudo\s+)?(bash|sh|zsh|python3?|node|perl|ruby)\b")
        out, lines, i = [], arg.split("\n"), 0
        while i < len(lines):
            ln = lines[i]; out.append(ln); i += 1
            m = HD.search(ln)
            if not m:
                continue
            seg = re.split(r"\$\(|;|&&|\|\||\(", ln[:m.start()])[-1].strip()
            if re.match(r"(cat|tee)\b", seg) and not EXEC.search(ln):
                term, dash = m.group(3), m.group(1) == "-"
                while i < len(lines) and (lines[i].lstrip("\t") if dash else lines[i]) != term:
                    i += 1
                i += 1
        arg = "\n".join(out)
        arg = re.sub(r"(state-log\.sh\s+\S+\s+line\s+)(\x22(?:[^\x22\\]|\\.)*\x22|\x27[^\x27]*\x27)", lambda m: m.group(1) + "\x22\x22", arg)
        arg = arg + " ; " + substitute(arg)
    # Dequote so `cat ".env"` is still seen; then take every path-looking word. A word is delimited by
    # whitespace / ; & | ( ) = , < > so `FOO=.env`, `(cat .env)`, `base64 <.env` and
    # `os.path.join("/x/.claude", ".jira-creds")` all count, while `process.env` (no delimiter before
    # `.env`) does not. An MCP reader's arguments (pathInProject, fileMask, query) are judged the same way.
    deq = arg.replace("\x22", " ").replace("\x27", " ")
    # an exclusion names the file to keep OUT: `grep -r --exclude=.env*` is the safe form, never a read
    deq = re.sub(r"--exclude(-dir)?=\S+", " ", deq)
    words = [w for w in re.split(r"[\s;&|()=,<>]+", deq) if w]
    aws, gh = ".aws" in deq, "gh" in deq
    for w in words:
        b = os.path.basename(w.rstrip("/")) or w
        if secret_base(b) or home_secret(w) or (aws and b == "credentials") or (gh and b == "hosts.yml"):
            return b
        # A glob that can only resolve to protected files is a read of them: `.env*`, `--include=.env*`,
        # `.jira-cred?`, `.[e]nv`, `id_rsa*` (the shell or the tool expands it after we have judged the text).
        if glob_hits(w):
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
            if not t or os.path.basename(t[0]) not in ("grep", "egrep", "fgrep"):
                continue
            if not any(re.fullmatch(r"-[a-zA-Z]*[rR][a-zA-Z]*|--recursive|--dereference-recursive", x) for x in t[1:]):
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
