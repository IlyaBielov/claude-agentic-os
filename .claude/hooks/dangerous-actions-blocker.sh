#!/usr/bin/env bash
# dangerous-actions-blocker.sh — PreToolUse(Bash) safety backstop.
# Blocks a small set of high-blast-radius commands (exit 2 + stderr → Claude self-corrects).
# Backstop only: permission prompts are still the primary guard. No jq (uses python3).
#
# Design: fail-OPEN on parse errors or non-Bash tools (never brick a legit session);
# block ONLY on high-confidence destructive patterns. Keep the list tight to avoid
# false blocks that train the user to disable the hook.
#
# ONE python3 process judges the whole command (2026-10-12). It runs before EVERY Bash call: the
# bash version forked ~25 `grep`s on top of the parse and cost ~80 ms a call; this one ~20 ms. The
# regexes are the old POSIX ones verbatim, `[[:space:]]` spelled `\s` — a match EXISTS under Python's
# leftmost-first exactly when it does under grep's leftmost-longest, so every rule judges the same.
#
# TWO passes (2026-10-16 audit): the rules judge the command as written, then — when it differs — the
# command as the shell will run it: every `bash|sh|zsh -c '…'` and `eval '…'` body unpacked as a command
# of its own, quoted multi-word prose dropped, and `NAME=value` assignments the same line makes
# substituted into `$NAME` (`X=--force; git push $X`). Before that pass, all four hid a force-push.
# Fixtures for both directions: scripts/health/hooks-contract-test.sh — run it after any edit.
set -uo pipefail

read -r -d '' PY <<'PY'
import sys, os, json, re, fnmatch, subprocess

def main():
    try:
        d = json.load(sys.stdin)
    except Exception:
        return 0
    if not isinstance(d, dict) or d.get("tool_name") != "Bash":
        return 0
    ti = d.get("tool_input") or {}
    raw = ti.get("command") or ""
    if not isinstance(raw, str):
        return 0
    raw = raw.replace("\\\n", " ")

    # The command is flattened to ONE line for the rules below:
    #  - a DATA heredoc body (`cat > f <<EOF`, `cat <<EOF` inside $(…), `tee f <<EOF`) is dropped — it is
    #    text written to a file / a commit message, never executed; a heredoc fed to a shell or an
    #    interpreter (`bash <<EOF`, `cat <<EOF | sh`) is kept, so it cannot smuggle a command past us;
    #  - a line continuation joins with a space, every other newline becomes `;` — a newline IS a
    #    command boundary, so a dangerous command on line 2 is still anchored by CB.
    HD = re.compile(r"<<(-?)[ \t]*([\x27\x22]?)([A-Za-z_][A-Za-z0-9_]*)\2")
    EXEC = re.compile(r"\|\s*(sudo\s+)?(bash|sh|zsh|python3?|node|perl|ruby)\b")
    out, lines, i = [], raw.split("\n"), 0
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
    SHOWN = " ; ".join(out)
    if SHOWN == "":
        return 0
    ROOT = os.environ.get("CLAUDE_PROJECT_DIR") or os.path.realpath(os.path.join(os.path.dirname(sys.argv[1]), "..", ".."))
    HOME = os.environ.get("HOME", "")
    # a subagent's call carries agent_id / agent_type; the main loop's does not
    SUBAGENT = bool(d.get("agent_id") or d.get("agent_type"))
    CWD = str(d.get("cwd") or ROOT)

    def block(reason):
        sys.stderr.write("dangerous-actions-blocker: refused to run this command.\nReason: %s\nCommand: %s\nIf this is genuinely intended, run it yourself or rephrase.\n" % (reason, SHOWN))
        sys.exit(2)

    # `need`: words the rule's regex cannot match without. Compiling ~30 regexes is most of a
    # call's cost, so a rule whose words are absent is decided without compiling it. A word is a str
    # (must occur) or a tuple (one of them must); under re.I they are matched lower-cased.
    def has(pattern, text, flags=0, need=()):
        hay = text.lower() if flags & re.I else text
        for w in need:
            if not any(x in hay for x in ((w,) if isinstance(w, str) else w)):
                return False
        return re.search(pattern, text, flags) is not None

    # PROSE = the command as the shell will run it, minus what is only text: every quoted string that holds
    # a space (a commit message, an echoed sentence) is dropped, a quoted single word is kept dequoted
    # (`"/tmp/x"` is still the argument), and the body of `bash|sh|zsh -c '…'` or `eval '…'` is kept as its
    # own command (it RUNS). A quote-aware scan, so an apostrophe inside "don't" does not pair with a later quote.
    def prose(text, depth=0):
        out, i, n = [], 0, len(text)
        while i < n:
            ch = text[i]
            if ch in "\x22\x27":
                j, buf = i + 1, []
                while j < n and text[j] != ch:
                    if ch == "\x22" and text[j] == "\\" and j + 1 < n:
                        buf.append(text[j + 1]); j += 2; continue
                    buf.append(text[j]); j += 1
                body = "".join(buf)
                before = "".join(out)
                if depth < 3 and re.search(r"(\b(bash|sh|zsh)(\s+-[a-zA-Z]+)*\s+-[a-zA-Z]*c|(^|[;&|(\s])eval)\s*$", before):
                    out.append(" ; " + prose(body, depth + 1) + " ; ")
                elif re.search(r"\s", body):
                    out.append(" ")
                else:
                    out.append(body)
                i = j + 1
                continue
            out.append(ch); i += 1
        return "".join(out)

    # `NAME=value` assignments the command makes (a plain or quoted value; never one built from `$(…)` or
    # backticks — those are not known before the shell runs) substituted where `$NAME` / `${NAME}` is used.
    def substitute(text):
        vals = {}
        for m in re.finditer(r"(^|[;&|(\s])(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(\x22[^\x22]*\x22|\x27[^\x27]*\x27|[^\s;&|]*)", text):
            v = m.group(3)
            if v[:1] in "\x22\x27":
                v = v[1:-1]
            if "$(" in v or "`" in v:
                continue
            vals[m.group(2)] = v
        for k in sorted(vals, key=len, reverse=True):
            text = re.sub(r"\$\{" + k + r"\}|\$" + k + r"(?![A-Za-z0-9_])", lambda _m, v=vals[k]: v, text)
        return text

    def rules(CMD):
        # Dequoted copy: quote chars stripped so a quoted target (rm -rf "$HOME") is still
        # caught, while command-boundary anchoring (CB) stops a dangerous string that merely
        # appears INSIDE a quoted argument (e.g. git commit -m "...git reset --hard...") from
        # tripping the guard — those false blocks are what train users to disable the hook.
        DEQ = CMD.replace('"', "").replace("'", "")
        CB = r"(^|[;&|(])\s*"   # command position: start of line, or right after ; & | (
        # Optional wrapper prefix at command position — so `sudo rm -rf /`, `env X=y rm -rf /`,
        # `time chmod -R 777 ~`, `xargs rm -rf /`, `eval git push -f` don't slip past a command-boundary-anchored
        # rule. Matches zero+ leading VAR=val assignments and/or wrapper commands before the real command.
        WRAP = r"([A-Za-z_][A-Za-z0-9_]*=[^\s]*\s+|(sudo|doas|env|nice|time|command|xargs|nohup|setsid|exec|eval|then|do|else)\s+)*"
        # git global options between `git` and the subcommand — `git -C <dir> push --force` is the HOUSE
        # STYLE (CLAUDE.md: `git -C <dir>` for git), so a rule spelled `git\s+push` never saw it.
        GITOPT = r"(\s+(-C|-c|--git-dir|--work-tree|--namespace)(\s+|=)[^\s;&|]+|\s+(--no-pager|--bare|--no-replace-objects|-P))*"
        GIT = "git" + GITOPT + r"\s+"
        ROOTHOME = r"(/|/\*|~|~/|\$HOME|\$\{HOME\}|/home/[a-zA-Z0-9_.-]+)/?(\s|$)"

        # segs <subcommand-regex> — every `git [globalopts] <sub> …` segment at command position
        def segs(sub, word):
            if "git" not in CMD or word not in CMD:
                return []
            return [m.group(0) for m in re.finditer(CB + WRAP + GIT + "(" + sub + r")(\s[^;&|]*)?", CMD)]

        # --- High-confidence destructive patterns ---
        # rm with any recursive/force flag (combined -rf, split -r -f, or --recursive/--force,
        # any order) targeting the whole filesystem root or $HOME. Whole root/home only;
        # subdir deletes (rm -rf $HOME/proj, rm -rf ./build) are deliberately still allowed.
        if has(CB + WRAP + r"rm\s+([^;&|]*\s)?(-[a-zA-Z]*[rRfF][a-zA-Z]*|--recursive|--force)(\s[^;&|]*)?\s" + ROOTHOME, DEQ, need=("rm",)):
            block("recursive/force delete of a root/home path")
        # …and of the CURRENT directory as a whole (`.`, `..`, `*`, `./*`): inside a ticket worktree that is
        # every uncommitted edit at once. A named subdirectory (`./build`, `dist/*`) stays free.
        if has(CB + WRAP + r"rm\s+([^;&|]*\s)?(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)(\s[^;&|]*)?\s(\.\.?/?|\*|\.\.?/\*)(\s|$)", DEQ, need=("rm",)):
            block("recursive delete of the current directory as a whole — name the subdirectory you mean")

        # rm with --no-preserve-root is never legitimate for an agent
        if has(r"rm\s[^;&|]*--no-preserve-root", DEQ, need=("--no-preserve-root",)):
            block("rm --no-preserve-root")

        # git force-push — `-f`, `--force`, a cluster (`-uf`, `-fu`) and a `+ref` refspec; --force-with-lease stays
        # allowed, judged within the SAME push segment (a lease on another command never licenses this one).
        for s in segs("push", "push"):
            s = s.replace('"', "").replace("'", "")   # judged dequoted: `"+feat"` / `'-f'` are the same push
            if "--force-with-lease" in s:
                continue
            if has(r"\s(-[a-zA-Z]*f[a-zA-Z]*|--force)(\s|$)", s):
                block("git force push (use --force-with-lease if you must)")
            if has(r"\s\+[^\s]+", s):
                block("git push +ref is a force push (use --force-with-lease if you must)")

        # git hard reset / clean -f that discards work (clean WITHOUT -f is a dry-run/no-op → allowed)
        if has(CB + WRAP + GIT + r"(reset\s+--hard|clean\s+(-[a-zA-Z]*[fF][a-zA-Z]*|--force))", CMD, need=("git", ("reset", "clean"))):
            block("git command that permanently discards uncommitted work")

        # --- Project git-flow guard (user rule, ABSOLUTE): NEVER create a feature branch from
        # an integration branch. Branches are cut STRICTLY from main; PRs still TARGET dev.
        # Matches the branch-CREATE forms only — plain `git fetch/log/diff origin/dev` and
        # `gh pr create --base dev` (the required PR target) are intentionally NOT matched.
        # Learned from ISTL-7101 r2: a dev-cut branch dragged in dev-only tripwire code.
        INTNAME = r"(dev|develop|development|master|staging|stage|release[A-Za-z0-9._/-]*)"
        DEVRE = r"(refs/remotes/[^/\s]+/|remotes/[^/\s]+/|refs/heads/|origin/|upstream/)?" + INTNAME
        # a revision suffix still names the integration tip: origin/dev~0, dev^, dev^{commit}, dev@{1}
        REV = r"([~^][0-9]*|\^\{[^}]*\}|@\{[^}]*\})*"
        END = r"([\s;&|)]|$)"
        # env-var override that forces the base (exactly how ISTL-7101 r2 went wrong)
        if has(r"WORKTREE_BASE_BRANCH=" + DEVRE + r"(\s|$)", CMD, re.I, need=("worktree_base_branch=",)):
            block("forcing a forbidden base via WORKTREE_BASE_BRANCH — cut from main only (PR still targets dev)")

        # bare <ref> — quotes, a push `+`, refs/heads/, refs/remotes/<r>/, origin/ and upstream/ stripped
        def bare(n):
            n = n.replace('"', "").replace("'", "")
            n = n[1:] if n.startswith("+") else n
            n = n[len("refs/heads/"):] if n.startswith("refs/heads/") else n
            n = re.sub(r"^refs/remotes/[^/]*/", "", n, count=1)
            n = re.sub(r"^remotes/[^/]*/", "", n, count=1)
            n = n[len("origin/"):] if n.startswith("origin/") else n
            n = n[len("upstream/"):] if n.startswith("upstream/") else n
            return n

        # is_int <ref> — true when the ref (and a revision suffix) names an integration branch
        def is_int(n):
            return re.fullmatch(INTNAME + REV, bare(n), re.I) is not None

        # git worktree add [...] origin/dev   (dev as the start-point commit-ish). `--detach` without -b/-B
        # creates NO branch — merge-to-dev.sh's scratch worktree `worktree add --detach <dir> origin/dev`.
        for s in segs(r"worktree\s+add", "worktree"):
            if not has(r"\s" + DEVRE + REV + r"(\s|$)", s, re.I):
                continue
            if has(r"\s--detach(\s|$)", s) and not has(r"\s-[bB](\s|$)", s):
                continue
            block("git worktree add from an integration branch — cut from main only")
        # git checkout [--track] -b/-B NAME origin/dev   |   git switch -c/-C/--create NAME [--track] origin/dev
        # (plain `git checkout dev` / `git checkout --track origin/dev` only LOOK at dev — no new feature name)
        if has(CB + WRAP + GIT + r"(checkout|switch)\s([^;&|]*\s)?(-[bBcC]\s*|(--create|--force-create)(=|\s+))[^;&|]*\s" + DEVRE + REV + END, CMD, re.I, need=("git", ("checkout", "switch"))):
            block("creating a branch from an integration branch — cut from main only")
        # git branch [-f|--track|-t …] NAME [opts] origin/dev[~N]   (create/move a branch onto an integration
        # tip). Only creation flags may precede NAME, so `--contains/--merged origin/dev`, `-a`, `-d` stay free.
        BOPT = r"(\s+(-f|--force|-t|--track(=[a-z]+)?|--no-track|-q|--quiet|--create-reflog|--recurse-submodules))*"
        if has(CB + WRAP + GIT + "branch" + BOPT + r"\s+[^-\s;&|][^\s;&|]*" + BOPT + r"\s+" + DEVRE + REV + END, CMD, re.I, need=("git", "branch")):
            block("creating a branch from an integration branch — cut from main only")
        # git update-ref refs/heads/NAME origin/dev   (plumbing spelling of the same cut)
        for s in segs("update-ref", "update-ref"):
            t = s.split()
            for k in range(len(t) - 1):
                r = t[k].replace('"', "").replace("'", "")
                if r.startswith("refs/heads/") and not is_int(r) and is_int(t[k + 1]):
                    block("update-ref pointing a branch at an integration branch — cut from main only")
        # git push <remote> origin/dev:feature/X   (an integration ref pushed INTO a non-integration name
        # creates/moves that feature branch onto dev). `HEAD:dev` (merge-to-dev) and `dev:dev` stay free.
        # A push that DELETES a shared branch on the remote — `--delete dev`, `-d main`, the `:dev` refspec —
        # or rewrites the remote wholesale (`--mirror`, `--prune`) is refused too (2026-10-16: all passed).
        for s in segs("push", "push"):
            toks = [r.replace('"', "").replace("'", "") for r in s.split()]
            shared = lambda n: is_int(n) or re.fullmatch(r"main" + REV, bare(n)) is not None
            if "--mirror" in toks or "--prune" in toks:
                block("git push --mirror / --prune deletes or overwrites remote branches wholesale")
            deleting = "--delete" in toks or "-d" in toks
            for r in toks:
                if ":" not in r:
                    if deleting and shared(r):
                        block("deleting a shared branch (%s) on the remote" % r)
                    continue
                src, dst = r.split(":", 1)
                if src == "" and dst != "" and shared(dst):
                    block("the :%s refspec deletes a shared branch on the remote" % dst)
                if dst != "" and is_int(src) and not is_int(dst):
                    block("pushing an integration branch into a feature branch — cut from main only")

        # --- Hook integrity (CLAUDE.md § Entry points: "A hook rejection means STOP — never --no-verify").
        # Judged on a copy with quoted strings removed, so a commit message quoting the flag never trips it.
        NOQ = re.sub(r"'[^']*'", "", re.sub(r'"[^"]*"', "", CMD))
        if has(CB + WRAP + GIT + r"(commit|push|merge|rebase|am|cherry-pick|revert)(\s[^;&|]*)?\s--no-verify(\s|$)", NOQ, need=("--no-verify",)):
            block("--no-verify skips the repo's git hooks — a hook rejection means STOP, never a bypass")
        # `-n` is --no-verify for commit only (for push/clean it is --dry-run), also inside a flag cluster (-an, -sn)
        if has(CB + WRAP + GIT + r"commit(\s[^;&|]*)?\s-[a-zA-Z]*n[a-zA-Z]*(\s|$)", NOQ, need=("git", "commit")):
            block("git commit -n (--no-verify) skips the repo's git hooks — a hook rejection means STOP, never a bypass")
        # core.hooksPath pointed elsewhere = every repo hook silently off. merge-to-dev.sh owns the one sanctioned
        # use, inside its own merge worktree — the agent's command line never needs it.
        if has(r"core\.hooksPath=|" + CB + WRAP + GIT + r"config(\s[^;&|]*)?\score\.hooksPath\s+[^-\s]", NOQ, need=("core.hooksPath",)):
            block("redirecting core.hooksPath disables the repo's git hooks (merge-to-dev.sh owns the only sanctioned use)")
        # husky's own documented off-switch (`HUSKY=0 git commit`) is the same bypass without a git flag
        if has(CB + r"((export|env)\s+)?([A-Za-z_][A-Za-z0-9_]*=[^\s;&|]*\s+)*(HUSKY=0|HUSKY_SKIP_HOOKS=[^\s;&|]+)([\s;&|]|$)", NOQ, need=("HUSKY",)):
            block("HUSKY=0 switches the repo's git hooks off — a hook rejection means STOP, never a bypass")

        # --- dev never flows INTO a feature (git-flow rule 3, the other direction): merge / pull / rebase /
        # reset onto an integration ref. Conflicts with dev are resolved in the merge commit by merge-to-dev.sh,
        # which runs them in its own scratch worktree — never on the agent's command line. Read-only forms
        # (`log origin/dev..HEAD`, `diff origin/dev...X`, `merge-base`, `branch --merged origin/dev`) stay free.
        if has(CB + WRAP + GIT + r"(merge|rebase|pull|reset)(\s[^;&|]*)?\s" + DEVRE + REV + END, CMD, re.I, need=("git", ("merge", "rebase", "pull", "reset"))):
            block("merging / rebasing / resetting a feature onto an integration branch — dev never flows into a feature (merge-to-dev.sh resolves conflicts in the merge commit)")

        # --- Work-discarding forms beyond reset --hard / clean -f (2026-10-09 audit) ---
        # `checkout -- <paths>` / `checkout -f` / `restore <paths>` (without --staged) overwrite uncommitted edits;
        # `stash drop|clear` and `reset --keep` throw saved work away. `restore --staged` only unstages → allowed.
        if has(CB + WRAP + GIT + r"checkout(\s[^;&|]*)?\s(--|-[a-zA-Z]*f[a-zA-Z]*|--force)(\s|$)", NOQ, need=("git", "checkout")):
            block("git checkout -- / -f discards uncommitted work — commit or stash it, or ask the user")
        # …and the same discard without the `--` (2026-10-16: `git checkout .` passed): a pathspec — `.`, a glob,
        # `:/`, a `<tree-ish> <path>` pair — or one argument that is an existing path and not a ref. A branch
        # switch (`git checkout feature/x`, `git checkout -`) stays free; branch creation is judged above.
        for s in segs("checkout", "checkout"):
            toks = [t.replace('"', "").replace("'", "") for t in s.split()]
            k = toks.index("checkout") if "checkout" in toks else -1
            pre, args = toks[:k], toks[k + 1:]
            if any(a in ("-b", "-B", "--orphan", "--detach", "-p", "--patch") or a.startswith("--orphan=") for a in args):
                continue
            plain = [a for a in args if not a.startswith("-")]
            if not plain:
                continue
            if len(plain) >= 2 or any(a in (".", "./", "*") or a.startswith((":/", "./")) or re.search(r"[*?\[]", a) for a in plain):
                block("git checkout <path> discards uncommitted edits to that path — commit or stash it, or ask the user")
            base = CWD
            if "-C" in pre and pre.index("-C") + 1 < len(pre):
                base = os.path.join(CWD, pre[pre.index("-C") + 1])
            a = plain[0]
            if os.path.exists(os.path.join(base, a)):
                isref = subprocess.run(["git", "-C", base, "rev-parse", "--verify", "--quiet", a + "^{commit}"],
                                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0
                if not isref:
                    block("git checkout %s discards uncommitted edits to that path — commit or stash it, or ask the user" % a)
        if has(CB + WRAP + GIT + r"restore(\s[^;&|]*)?(\s|$)", NOQ, need=("git", "restore")) \
                and not has(CB + WRAP + GIT + r"restore(\s[^;&|]*)?\s(--staged|-S)(\s|$)", NOQ):
            block("git restore discards uncommitted work (only --staged unstages) — ask the user")
        if has(CB + WRAP + GIT + r"(stash\s+clear|reset\s+([^;&|]*\s)?--keep)(\s|$)", NOQ, need=("git", ("stash", "--keep"))):
            block("git stash clear or reset --keep throws saved work away — ask the user")
        # `stash drop` (2026-11-04, ISTL-7796): allowed only for ONE named entry (`stash@{n}`; git drops no SHA) whose work
        # is already back in the tree it is dropped from — every path the entry touches is dirty there or holds the
        # entry's version. An entry never applied (or another worktree's) leaves its paths clean → still blocked.
        for s in segs(r"stash\s+drop", "drop"):
            toks = [t.replace('"', "").replace("'", "") for t in s.split()]
            k = toks.index("drop")
            pre, refs = toks[:toks.index("stash")], [a for a in toks[k + 1:] if not a.startswith("-")]
            base = CWD
            if "-C" in pre and pre.index("-C") + 1 < len(pre):
                base = os.path.join(CWD, pre[pre.index("-C") + 1])
            why = stash_not_applied(base, refs)
            if why:
                block("git stash drop: %s — apply it first, or ask the user" % why)

        # --- An UNTRACKED script under .claude/scripts or .claude/skills/*/scripts is not the OS: `bash .claude/scripts/*`
        # is allow-listed, so a freshly written file there would run with no prompt. Tracked or staged = the OS.
        # (A rule against running a tracked script with UNSTAGED edits was tried 2026-10-16 and dropped: while the
        # OS is developed uncommitted, a 3000-call replay refused 40+ legitimate fe-check / doctor / history runs.)
        # A path written through a variable the same command sets (`R=/abs/ws; bash $R/.claude/scripts/x.sh`) is
        # resolved first — unresolved it read as untracked and refused a tracked script (twice, 2026-10-09).
        VARS = {"CLAUDE_PROJECT_DIR": ROOT, "HOME": HOME}
        # a guarded path spells `.claude/` itself, or builds it from variables (`$`)
        for m in [] if ".claude/" not in DEQ and "$" not in DEQ else re.finditer(r"(^|[;&|\s])[A-Za-z_][A-Za-z0-9_]*=[^\s;&|$]+", DEQ):
            a = m.group(0).lstrip(";&| \t\n\r\f\v")
            VARS[a.split("=", 1)[0]] = a.split("=", 1)[1]
        names = sorted(VARS, key=len, reverse=True)   # $RR before $R
        for mseg in [] if ".claude/" not in DEQ and "$" not in DEQ else re.finditer(r"[^;&|]+", DEQ):
            seg = mseg.group(0)   # by position: a repeated segment resolves against ITS own preceding `cd`
            t = seg.split()
            for k in range(len(t) - 1):
                if t[k] not in ("bash", "sh", "source", "."):
                    continue
                j = k + 1
                while j + 1 < len(t) and t[j].startswith("-"):   # bash -x / -e x.sh
                    j += 1
                p = t[j].replace('"', "").replace("'", "")
                for v in names:
                    p = p.replace("${" + v + "}", VARS[v]).replace("$" + v, VARS[v])
                # a relative path runs from the last `cd` before it, else the call's cwd: `cd .worktrees/X &&
                # bash ../../.claude/scripts/index/claude-db.sh` read as untracked when taken literally (L-073)
                if not p.startswith("/"):
                    base = CWD
                    for c in re.findall(r"(?:^|[;&|])\s*cd\s+([^\s;&|]+)", DEQ[:mseg.start()]):
                        c = c.replace('"', "").replace("'", "")
                        for v in names:
                            c = c.replace("${" + v + "}", VARS[v]).replace("$" + v, VARS[v])
                        base = os.path.join(base, c)
                    p = os.path.normpath(os.path.join(base, p))
                if not any(fnmatch.fnmatchcase(p, g) for g in ("*.claude/scripts/*", "*.claude/skills/*/scripts/*", "*.claude/hooks/*")):
                    continue
                rel = p[len(ROOT) + 1:] if p.startswith(ROOT + "/") else p
                tracked = subprocess.run(["git", "-C", ROOT, "ls-files", "--error-unmatch", "--", rel],
                                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0
                if not tracked:
                    block("%s is not tracked by the Agentic OS repo — an untracked script never runs unprompted (git add it after review, or run it yourself)" % rel)

        # --- Dumping the whole environment leaks every token the shell holds (be-serve.sh's .env, gh, npm).
        # «(env)» in prose (a python heredoc, a note) is no command: only a bare command or `$(env)` dumps it
        if has(r"(^|[;&|])\s*(printenv|env)\s*($|[;&|])", NOQ, need=("env",)) or \
           has(r"\$\(\s*(printenv|env)\s*\)", re.sub(r"'[^']*'", "", CMD), need=("env",)):   # "$(env)" runs inside double quotes
            block("a bare env/printenv dumps every secret in the environment — name the one variable you need")
        if has(CB + r"printenv\s+[A-Z0-9_]*(TOKEN|SECRET|PASSWORD|PASS|API_KEY|CREDS)", NOQ, re.I, need=("printenv",)):
            block("printing a credential variable — ask the user for the value you need")

        # piping a network fetch straight into a shell (backstop only: does NOT catch
        # bash <(curl …) or a two-step download-then-run — permission prompts cover those)
        if has(r"(curl|wget)\s[^;&|]*\|\s*(sudo\s+)?(bash|sh|zsh)(\s|$)", CMD, need=(("curl", "wget"), "|")):
            block("piping a downloaded script directly into a shell")

        PROSE = prose(CMD) if ("/tmp/" in CMD or "pgrep" in CMD) else CMD

        # a wait loop on `pgrep -f`: the pattern sits on the loop's OWN command line (`bash -c '… pgrep -f "ng
        # test" …'`), so pgrep always finds the loop itself and it spins to the 10-min ceiling. Prose in
        # implementer.md / spec-author.md did not stop it: 6 hung loops in main, verify and implementer
        # (2026-09-17 … 2026-10-14). Judged on PROSE (a message that mentions such a loop is not one): an
        # `until`/`while` at a command boundary whose condition or body — up to its `done` — runs pgrep with
        # `-f` in any flag cluster or `--full`, other flags (`-u ilya`) before it allowed.
        if has(r"(^|[;&|(]|\bdo|\bthen|\belse)\s*(until|while)\s(?:(?!\bdone\b).)*?\bpgrep\s+(?:[^;&|]*\s)?(-[a-zA-Z]*f[a-zA-Z]*|--full)\b", PROSE, need=("pgrep", ("until", "while"))):
            block("a wait loop on `pgrep -f` matches its own command line and never ends — a background task notifies you when it exits (or use Monitor); never poll for a process")

        # a fixed-name file straight under /tmp: every session and agent shares it (/tmp/x, /tmp/qa.js,
        # /tmp/test_out.txt — 70+ writes by implementer / verify / spec-author / forks, 2026-09 … 10), so
        # parallel work overwrites each other's files. The session scratchpad (/tmp/claude-<uid>/…) or a
        # `mktemp` name is private. Reading from /tmp and `mktemp` itself stay allowed. Judged on PROSE.
        # Writers: a redirection (incl. `>|`, `&>`), `of=`, an output option (`-o`, `--output=`) of the command
        # at command position (not `ls -o`, a long listing), and at command position tee / mkdir / touch, or
        # cp / mv / install / ln / rsync with a /tmp TARGET (last argument).
        TMPX = r"/tmp/(?!claude-\d+/)[^\s;&|)]"
        if has(r"(\d?>>?\|?|&>>?)\s*" + TMPX, PROSE, need=("/tmp/",)) \
           or has(r"\bof=" + TMPX, PROSE, need=("/tmp/",)) \
           or has(CB + WRAP + r"(?!ls\b)[\w./-]+(\s[^;&|]*)?\s(-o\s*|--output[= ]\s*)" + TMPX, PROSE, need=("/tmp/",)) \
           or has(CB + WRAP + r"(tee(\s+-a)?|mkdir(\s+-p)?|touch)\s+([^;&|]*\s)?" + TMPX, PROSE, need=("/tmp/",)) \
           or has(CB + WRAP + r"(cp|mv|install|ln|rsync)\s+[^;&|]*\s" + TMPX + r"[^\s;&|)]*\s*($|[;&|)])", PROSE, need=("/tmp/",)):
            block("writing a fixed-name file under /tmp, shared with every parallel session — write into your session scratchpad (the /tmp/claude-<uid>/…/scratchpad path from your instructions) or a `mktemp` name")

        # world-writable perms on a root/home tree — any 777 / a+rwx form, flag-order agnostic
        if has(CB + WRAP + r"chmod\s+([^;&|]*\s)?(0?777|a=?\+?rwx|ugo\+rwx)(\s[^;&|]*)?\s(/|~|~/|\$HOME|\$\{HOME\})(\s|$)", DEQ, need=("chmod",)):
            block("chmod 777/a+rwx on a root/home path")

        # Mongo dropDatabase from the shell — require the call parens so `grep dropDatabase`
        # and `git log --grep dropDatabase` (no parens) don't false-block
        if has(r"dropDatabase\s*\(", DEQ, need=("dropDatabase",)):
            block("MongoDB dropDatabase from the shell")

        # dd to a block device / mkfs
        if has(r"\bmkfs(\.|\s)|dd\s[^;&|]*of=/dev/", CMD, need=(("mkfs", "dd"),)):
            block("raw disk write / filesystem format")

    rules(SHOWN)
    # pass 2: what the shell will run — only when a nested shell, an eval or a `$NAME` could hide something
    if re.search(r"\b(bash|sh|zsh)\b[^;&|]*\s-[a-zA-Z]*c\b|\beval\b|\$[A-Za-z_{]", SHOWN):
        run = substitute(prose(SHOWN))
        if run != SHOWN:
            rules(run)
    return 0

def stash_not_applied(base, refs):
    """None when dropping `refs` loses nothing: one stash entry, and every path it holds is dirty in `base`'s tree
    or holds the entry's version there. Otherwise the reason. Anything unverifiable is a reason (fail closed)."""
    if len(refs) != 1:
        return "name exactly one entry (stash@{n}), never the implicit top"
    def git(*a):
        p = subprocess.run(["git", "-C", base] + list(a), stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
        return p.stdout if p.returncode == 0 else None
    sha = (git("rev-parse", "--verify", "--quiet", refs[0] + "^{commit}") or "").strip()
    if not sha or sha not in (git("stash", "list", "--format=%H") or "").split():
        return "%s is not a stash entry here" % refs[0]
    top = (git("rev-parse", "--show-toplevel") or "").strip()
    tracked = git("diff", "--name-only", "--no-renames", sha + "^1", sha)
    if tracked is None or not top:
        return "cannot read the entry"
    paths = [(p, sha) for p in tracked.split("\n") if p]
    if git("rev-parse", "--verify", "--quiet", sha + "^3") is not None:
        paths += [(p, sha + "^3") for p in (git("ls-tree", "-r", "--name-only", sha + "^3") or "").split("\n") if p]
    for p, src in paths:
        if (git("status", "--porcelain", "--", ":/" + p) or "").strip():
            continue
        want = (git("rev-parse", "--verify", "--quiet", "%s:%s" % (src, p)) or "").strip()
        f = os.path.join(top, p)
        have = (git("hash-object", "--", f) or "").strip() if os.path.isfile(f) else ""
        if want != have:
            return "%s still holds work not in this tree (%s)" % (refs[0], p)
    return None

try:
    sys.exit(main())
except SystemExit:
    raise
except Exception:
    sys.exit(0)   # fail-OPEN: a judge that crashes never bricks the session
PY

# fail-OPEN without python3, as the parse always did: a missing interpreter never bricks a session
command -v python3 >/dev/null 2>&1 || exit 0
exec python3 -I -S -c "$PY" "${BASH_SOURCE[0]}"
