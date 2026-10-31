#!/usr/bin/env python3
"""session-trace.py — the friction timeline of ONE ticket, read from the Claude Code transcripts.
Contract: the header of session-trace.sh. Deterministic only: which session worked on the KEY, what
went wrong when, how long each phase took. What it MEANS is the `retro` agent's job (/dev-retro).
"""
import json, os, re, sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

HERE = Path(__file__).resolve().parent
WS = HERE.parent.parent.parent
PROJ = Path(os.environ.get("ISTL_TRANSCRIPTS") or Path.home() / ".claude" / "projects" / re.sub(r"[^A-Za-z0-9]", "-", str(WS)))
KEY_RE = re.compile(r"^[A-Z][A-Z0-9]+-[0-9]+$")
KEY_IN = re.compile(r"\b([A-Z][A-Z0-9]+-\d+)\b")
ISO_RE = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:[+-]\d{2}:\d{2}|Z)")
ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
VERDICT = re.compile(r"^\s*(REFUSED|NEEDS-DECISION|ERROR|FAILED|TIMEOUT|STALE)\b[:( ]|RESULT: (FAIL|TIMEOUT)")
# A Bash command that names the ticket's own files or a ticket-scoped script anchors the session to it.
BASH_ANCHOR = re.compile(r"(?:\.claude/work|\.worktrees|e2e-tests/\.worktrees)/([A-Z][A-Z0-9]+-\d+)\b"
                         r"|\.claude/scripts/[\w/.-]+\.sh\s+(?:[a-z-]+\s+)?([A-Z][A-Z0-9]+-\d+)\b")
PATH_ANCHOR = re.compile(r"(?:\.claude/work|\.worktrees)/([A-Z][A-Z0-9]+-\d+)/")
SLOW_S = 180          # a foreground tool call longer than this is a time sink worth naming
IDLE_S = 600          # a gap above this between two entries is idle, not work
MAX_EVENTS = 260
AGENT_EVENTS = 6      # per subagent


def die(msg, code=2):
    print(msg)
    sys.exit(code)


def ts_of(d):
    t = d.get("timestamp")
    if not t:
        return None
    try:
        return datetime.fromisoformat(t.replace("Z", "+00:00"))
    except ValueError:
        return None


def loc(t):
    return t.astimezone().strftime("%m-%d %H:%M:%S") if t else "—"


def fmt_dur(s):
    s = int(s)
    if s < 60:
        return f"{s}s"
    if s < 3600:
        return f"{s // 60}m"
    return f"{s // 3600}h{(s % 3600) // 60:02d}m"


def one(s, n=220):
    s = ANSI.sub("", s or "").replace("\r", "")
    s = re.sub(r"\s*\n\s*", " | ", s.strip())
    return s if len(s) <= n else s[: n - 1] + "…"


def text_of(content):
    if isinstance(content, str):
        return content
    out = []
    for x in content or []:
        if isinstance(x, dict) and x.get("type") == "text":
            out.append(x.get("text", ""))
    return "\n".join(out)


def tool_head(name, inp):
    if name == "Bash":
        return "`" + one(inp.get("command", ""), 110) + "`"
    if name in ("Edit", "Write", "Read", "NotebookEdit"):
        return inp.get("file_path", "")
    if name == "Skill":
        return f"/{inp.get('skill', '')} {inp.get('args', '')}".strip()
    if name in ("Agent", "Task"):
        return f"{inp.get('subagent_type', 'agent')} «{inp.get('description', '')}»"
    if name == "AskUserQuestion":
        return " · ".join(q.get("header", "") for q in inp.get("questions", []))
    return one(json.dumps(inp, ensure_ascii=False), 110)


def anchors(d, key_hint=None):
    """→ (key, phase) a transcript entry pins the session to; phase only for a phase command."""
    m = d.get("message") or {}
    c = m.get("content")
    if d.get("type") == "user" and isinstance(c, str):
        cm = re.search(r"<command-name>/?([\w:-]+)</command-name>", c)
        if cm:
            args = (re.search(r"<command-args>(.*?)</command-args>", c, re.S) or [None, ""])[1]
            keys = set(KEY_IN.findall(args))
            name = cm.group(1)
            if len(keys) == 1:
                return keys.pop(), (name[4:] if name.startswith("dev-") else None)
            # a phase command typed without a key (the key comes from a selector): the next anchor adopts it
            return None, (name[4:] if name.startswith("dev-") and len(keys) == 0 else None)
    if d.get("type") != "assistant" or not isinstance(c, list):
        return None, None
    for b in c:
        if b.get("type") != "tool_use":
            continue
        inp, name = b.get("input") or {}, b.get("name")
        if name == "Skill":
            keys = set(KEY_IN.findall(str(inp.get("args", ""))))
            sk = str(inp.get("skill", ""))
            if len(keys) == 1:
                return keys.pop(), (sk[4:] if sk.startswith("dev-") else None)
            if not keys and sk.startswith("dev-"):
                return None, sk[4:]
        elif name == "Bash":
            keys = {a or b2 for a, b2 in BASH_ANCHOR.findall(inp.get("command", ""))}
            if len(keys) == 1:
                return keys.pop(), None
        elif name in ("Edit", "Write", "NotebookEdit"):
            mm = PATH_ANCHOR.search(inp.get("file_path", "") + "/")
            if mm:
                return mm.group(1), None
        elif name in ("Agent", "Task"):
            keys = set(KEY_IN.findall(inp.get("prompt", "")[:2000]))
            if len(keys) == 1:
                return keys.pop(), None
    return None, None


class Trace:
    def __init__(self, key, since, until, side=False):
        self.key, self.since, self.until, self.side = key, since, until, side
        self.events, self.sessions, self.agents, self.phases = [], [], [], {}
        self.agent_ids = {}       # toolUseId of an Agent spawn in the KEY's segment → (phase, desc)
        self.ac_green = set()     # criteria whose `fe-check ac <n>` passed once — a later red is friction
        self.ctx, self._ctx_ids = [], set()   # main-loop context per turn: input + cache_read + cache_creation

    def ev(self, t, src, phase, kind, text):
        self.events.append((t, src, phase or "—", kind, one(text)))

    def phase_acc(self, phase, field, v):
        p = self._ph.setdefault(phase or "—", {"active": 0, "wait": 0, "agents": 0, "calls": 0, "gates": 0,
                                                "first": None, "last": None})
        p[field] += v

    def scan_result(self, t, src, phase, name, inp, text, is_error, extra=None):
        """Classify one tool result. → True when it produced a friction event."""
        head = tool_head(name, inp)
        if text.startswith("Permission to use") or "doesn't want to proceed" in text[:200]:
            if name == "AskUserQuestion":
                self.ev(t, src, phase, "gate", f"Esc — selector declined ({head})")
            else:
                self.ev(t, src, phase, "denied", f"{name} {head} → {text[:160]}")
            return True
        if is_error and ("hook error" in text[:300] or "PreToolUse" in text[:120]):
            reason = (re.search(r"Reason:\s*(.+)", text) or [None, text[:200]])[1]
            hook = (re.search(r"hooks/([\w.-]+)", text) or [None, "hook"])[1]
            self.ev(t, src, phase, "hook", f"{hook}: {reason} ← {head}")
            return True
        lines = [l for l in ANSI.sub("", text).splitlines() if l.strip()]
        hits = [l for l in lines if VERDICT.search(l)]
        if hits and phase == "specs" and re.search(r"RESULT: FAIL \(test\)", hits[-1]):
            return False   # Specs is the RED step: a failing unit spec there is the point, not friction
        ac = re.search(r"fe-check\.sh\b[^\n]*\bac\s+(\d+)", inp.get("command", "")) if name == "Bash" else None
        if ac and phase == "implement":
            # the six-step flow runs Red inside Implement: a criterion's specs fail until its first PASS by design
            if any(l.lstrip().startswith("RESULT: PASS") for l in lines):
                self.ac_green.add(ac.group(1))
            elif hits and re.search(r"RESULT: FAIL \(ac\)", hits[-1]) and ac.group(1) not in self.ac_green:
                return False
        if hits:
            kind = "refused" if hits[-1].lstrip().startswith(("REFUSED", "NEEDS-DECISION")) else "fail"
            self.ev(t, src, phase, kind, f"{head} → {hits[-1].strip()}")
            return True
        if is_error:
            body = re.sub(r"^Exit code \d+\s*", "", text.strip())
            if not body or (name == "Bash" and re.match(r"\s*(grep|test|\[|ls|diff|cmp|pgrep)\b", inp.get("command", ""))):
                return False   # a no-match grep / a test that answered "no" is a question, not a failure
            self.ev(t, src, phase, "error", f"{head} → {body[:180]}")
            return True
        if "<tool_use_error>" in text[:40]:
            self.ev(t, src, phase, "error", f"{name} {head} → {text[:180]}")
            return True
        return False

    def gate(self, t, src, phase, inp, res):
        qs = inp.get("questions", [])
        ans = (res or {}).get("answers") or {}
        notes = (res or {}).get("annotations") or {}
        for q in qs:
            a = ans.get(q.get("question", ""))
            labels = [o.get("label", "") for o in q.get("options", [])]
            note = (notes.get(q.get("question", "")) or {}).get("notes", "")
            self.phase_acc(phase, "gates", 1)
            if a is None:
                how = "без відповіді"
            elif a in labels:
                i = labels.index(a)
                if i == 0 and not note:
                    continue          # the recommended option, no note: the gate went as proposed
                how = f"«{a}» — варіант {i + 1}/{len(labels)}{' (не рекомендований)' if i else ''}"
            elif any(x.strip() in labels for x in a.split(",")):
                how = f"«{a}» — кілька варіантів"
            else:
                how = f"вільний текст «{a}»"
            self.ev(t, src, phase, "gate", f"{q.get('header', '?')}: {how}{' · нотатка: ' + note if note else ''}")

    def main_transcript(self, f: Path):
        sid = f.stem[:8]
        uses = {}                      # tool_use_id → (name, input, t, phase)
        cur_key, phase, pending = None, None, None
        ev0, ag0, self._ph = len(self.events), set(self.agent_ids), {}
        first = last = None
        prev_t, steer, gates, errs, cmds = None, 0, 0, 0, []
        repeats = {}
        with open(f, encoding="utf-8", errors="replace") as fh:
            for ln, raw in enumerate(fh, 1):
                try:
                    d = json.loads(raw)
                except ValueError:
                    continue
                t = ts_of(d)
                k, ph = anchors(d)
                if not k and ph:
                    pending = ph
                if k:
                    if k != cur_key:
                        phase = None
                    cur_key = k
                    if not ph and pending:
                        ph, pending = pending, None
                    if ph:
                        phase = ph
                        if k == self.key:
                            cmds.append(ph)
                            self.ev(t, f"{sid}:{ln}", ph, "phase", f"/dev-{ph} {k}")
                mine = cur_key == self.key and t and (not self.since or t >= self.since) and (not self.until or t <= self.until)
                if d.get("type") == "system" and d.get("subtype") == "compact_boundary" and mine:
                    pre = (d.get("compactMetadata") or {}).get("preTokens")
                    self.ev(t, f"{sid}:{ln}", phase, "compact", f"контекст стиснуто ({(d.get('compactMetadata') or {}).get('trigger', '?')}, {pre} токенів)")
                    continue
                if mine and d.get("type") == "assistant":
                    msg = d.get("message") or {}
                    u, mid = msg.get("usage") or {}, msg.get("id")
                    if u and mid not in self._ctx_ids:   # one API turn spans several lines with the same id
                        self._ctx_ids.add(mid)
                        self.ctx.append(sum(int(u.get(x) or 0) for x in ("input_tokens", "cache_read_input_tokens",
                                                                          "cache_creation_input_tokens")))
                if d.get("type") not in ("user", "assistant") or not mine:
                    if d.get("type") in ("user", "assistant") and t:
                        prev_t = t
                    continue
                first = first or t
                last = t
                is_wait = False
                m = d.get("message") or {}
                c = m.get("content")
                if d.get("type") == "assistant" and isinstance(c, list):
                    for b in c:
                        if b.get("type") == "tool_use":
                            inp = b.get("input") or {}
                            uses[b["id"]] = (b.get("name"), inp, t, phase)
                            self.phase_acc(phase, "calls", 1)
                            if b.get("name") in ("Agent", "Task", "Workflow"):
                                self.phase_acc(phase, "agents", 1)
                                self.agent_ids[b["id"]] = (phase, inp.get("description") or inp.get("scriptPath") or "workflow")
                            if b.get("name") == "Bash":
                                h = re.sub(r"\d+", "#", inp.get("command", "")[:90])
                                repeats[(phase, h)] = repeats.get((phase, h), 0) + 1
                elif d.get("type") == "user":
                    if isinstance(c, list) and any(isinstance(b, dict) and b.get("type") == "tool_result" for b in c):
                        for b in c:
                            if not (isinstance(b, dict) and b.get("type") == "tool_result"):
                                continue
                            name, inp, t0, ph0 = uses.get(b.get("tool_use_id"), ("?", {}, None, phase))
                            txt = text_of(b.get("content")) if not isinstance(b.get("content"), str) else b.get("content")
                            if name == "AskUserQuestion":
                                is_wait = True
                                gates += 1
                                if t0 and t:
                                    self.phase_acc(ph0, "wait", (t - t0).total_seconds())
                                if "doesn't want to proceed" in (txt or "")[:200]:
                                    self.ev(t, f"{sid}:{ln}", ph0, "gate", f"Esc — selector declined ({tool_head(name, inp)})")
                                else:
                                    self.gate(t, f"{sid}:{ln}", ph0, inp, d.get("toolUseResult") if isinstance(d.get("toolUseResult"), dict) else None)
                                continue
                            if self.scan_result(t, f"{sid}:{ln}", ph0, name, inp, txt or "", bool(b.get("is_error"))):
                                errs += 1
                            if name == "Bash" and t0 and t and not inp.get("run_in_background"):
                                dur = (t - t0).total_seconds()
                                if dur > SLOW_S:
                                    self.ev(t, f"{sid}:{ln}", ph0, "slow", f"{fmt_dur(dur)} — {tool_head(name, inp)}")
                    elif not d.get("isMeta") and not d.get("isCompactSummary"):
                        txt = text_of(c).strip()
                        if txt.startswith("[Request interrupted by user"):
                            self.ev(t, f"{sid}:{ln}", phase, "interrupt", txt)
                        elif txt.startswith("<bash-input>"):
                            # the user ran a command by hand (`!`) — usually because the system could not
                            self.ev(t, f"{sid}:{ln}", phase, "manual", re.sub(r"</?bash-input>", "", txt))
                        elif txt.startswith(("<bash-stdout>", "<bash-stderr>")):
                            pass
                        elif txt and not txt.startswith(("<command-", "<task-notification>", "Another Claude session sent",
                                                         "<local-command", "Base directory for this skill", "<system-reminder>",
                                                         "Caveat:", "This session is being continued")):
                            steer += 1
                            self.ev(t, f"{sid}:{ln}", phase, "steer", txt)
                if prev_t and t:
                    gap = (t - prev_t).total_seconds()
                    if not is_wait and 0 < gap <= IDLE_S:
                        self.phase_acc(phase, "active", gap)
                prev_t = t
                p = self._ph.get(phase or "—")
                if p is not None:
                    p["first"] = p["first"] or t
                    p["last"] = t
        for (ph, h), n in repeats.items():
            if n >= 4:
                self.ev(last, f"{sid}", ph, "loop", f"та сама команда ×{n}: `{one(h, 90)}`")
        if not first:
            return
        side = not cmds
        if side and not self.side:
            # a session that never ran a phase command for the KEY (OS work that touched its files):
            # listed, its events left out — `--all` keeps them
            del self.events[ev0:]
            for k in set(self.agent_ids) - ag0:
                del self.agent_ids[k]
        else:
            for ph, v in self._ph.items():
                p = self.phases.setdefault(ph, {"active": 0, "wait": 0, "agents": 0, "calls": 0, "gates": 0, "first": None, "last": None})
                for fld in ("active", "wait", "agents", "calls", "gates"):
                    p[fld] += v[fld]
                p["first"] = min(x for x in (p["first"], v["first"]) if x) if (p["first"] or v["first"]) else None
                p["last"] = max(x for x in (p["last"], v["last"]) if x) if (p["last"] or v["last"]) else None
        self.sessions.append((sid, f, first, last, cmds, steer, gates, errs, side))

    def subagents(self, f: Path):
        d = f.with_suffix("")
        for meta in sorted((d / "subagents").glob("agent-*.meta.json")):
            try:
                mt = json.loads(meta.read_text())
            except (OSError, ValueError):
                continue
            if mt.get("toolUseId") not in self.agent_ids:
                continue
            phase, desc = self.agent_ids[mt["toolUseId"]]
            jf = meta.with_name(meta.name.replace(".meta.json", ".jsonl"))
            aid = jf.stem.replace("agent-", "")[:8]
            uses, first, last, calls, n_ev = {}, None, None, 0, 0
            before = len(self.events)
            try:
                fh = open(jf, encoding="utf-8", errors="replace")
            except OSError:
                continue
            with fh:
                for ln, raw in enumerate(fh, 1):
                    try:
                        e = json.loads(raw)
                    except ValueError:
                        continue
                    t = ts_of(e)
                    if t:
                        first, last = first or t, t
                    c = (e.get("message") or {}).get("content")
                    if not isinstance(c, list):
                        continue
                    for b in c:
                        if not isinstance(b, dict):
                            continue
                        if b.get("type") == "tool_use":
                            uses[b["id"]] = (b.get("name"), b.get("input") or {})
                            calls += 1
                        elif b.get("type") == "tool_result" and n_ev < AGENT_EVENTS:
                            name, inp = uses.get(b.get("tool_use_id"), ("?", {}))
                            txt = text_of(b.get("content")) if not isinstance(b.get("content"), str) else b.get("content")
                            if self.scan_result(t, f"a:{aid}:{ln}", phase, name, inp, txt or "", bool(b.get("is_error"))):
                                n_ev += 1
            for i in range(before, len(self.events)):
                tt, s, p, k, x = self.events[i]
                self.events[i] = (tt, s, p, k, f"[{mt.get('agentType', 'agent')}] {x}")
            dur = (last - first).total_seconds() if first and last else 0
            self.agents.append((first, aid, mt.get("agentType", "?"), desc, phase, dur, calls, n_ev))

    def render(self, state_src):
        out = [f"# session-trace · {self.key}", ""]
        out.append(f"Згенеровано {datetime.now().astimezone().replace(microsecond=0).isoformat()} · "
                   f"вікно {loc(self.since)} → {loc(self.until) if self.until else 'зараз'} · state: {state_src}")
        out.append("Деталі події: `bash .claude/scripts/close/session-trace.sh --at <src>` (src = `<session>:<line>` або `a:<agent>:<line>`).")
        out += ["", "## Сесії", ""]
        if not self.sessions:
            out.append("- транскриптів цього тікета не знайдено")
        for sid, f, a, b, cmds, steer, gates, errs, side in sorted(self.sessions, key=lambda s: s[2]):
            out.append(f"- `{sid}` · {loc(a)} → {loc(b)} · фази: {', '.join(dict.fromkeys(cmds)) or '—'} · "
                       f"вказівок користувача {steer} · селекторів {gates} · збоїв {errs}"
                       + (" · побічна (без фазових команд — події не показано, `--all` покаже)" if side and not self.side else ""))
        if self.ctx:   # history.sh stats reads this line back
            out.append(f"- Контекст по ходах (input+cache_read+cache_creation): max {max(self.ctx)} · "
                       f"avg {sum(self.ctx) // len(self.ctx)} · ходів {len(self.ctx)}")
        out += ["", "## Фази — час із транскриптів", "",
                "active = робота агента (паузи > 10 хв не рахуються) · wait = людина на селекторі · "
                "селектори = питань показано (у Подіях — лише ті, де відповідь не перший варіант)", ""]
        for ph, p in sorted(self.phases.items(), key=lambda kv: kv[1]["first"] or datetime.max.replace(tzinfo=timezone.utc)):
            n = sum(1 for e in self.events if e[2] == ph and e[3] not in ("phase", "gate"))
            out.append(f"- {ph} · active {fmt_dur(p['active'])} · wait {fmt_dur(p['wait'])} · викликів {p['calls']} · "
                       f"агентів {p['agents']} · селекторів {p['gates']} · тертя {n}")
        out += ["", "## Агенти", ""]
        if not self.agents:
            out.append("- немає")
        for first, aid, typ, desc, ph, dur, calls, n_ev in sorted(self.agents, key=lambda a: a[0] or datetime.max.replace(tzinfo=timezone.utc)):
            out.append(f"- `a:{aid}` · {typ} · «{one(desc, 70)}» · {ph or '—'} · {fmt_dur(dur)} · викликів {calls} · збоїв {n_ev}")
        evs = sorted([e for e in self.events if e[0]], key=lambda e: e[0])
        # the same failure in the same phase → one line with a count
        seen, merged = {}, []
        for e in evs:
            k = (e[2], e[3], re.sub(r"\d+", "#", e[4][:90]))
            if e[3] not in ("phase", "steer", "gate") and k in seen:
                merged[seen[k]][5] += 1
                continue
            seen[k] = len(merged)
            merged.append(list(e) + [1])
        counts = {}
        for e in merged:
            if e[3] not in ("phase",):
                counts[e[3]] = counts.get(e[3], 0) + e[5]
        out += ["", "## Події", "",
                "kind: phase · gate (відповідь не перший варіант, вільний текст, нотатка, Esc) · steer (людина втрутилась "
                "текстом) · manual (людина запустила команду сама) · interrupt · refused · fail · hook · denied · error · "
                "slow · loop · compact", ""]
        out.append("Разом: " + (" · ".join(f"{k} {v}" for k, v in sorted(counts.items(), key=lambda kv: -kv[1])) or "—"))
        out.append("")
        if len(merged) > MAX_EVENTS:
            keep = [e for e in merged if e[3] in ("phase", "gate", "steer", "manual", "interrupt", "hook", "denied", "refused")]
            rest = [e for e in merged if e not in keep][: max(0, MAX_EVENTS - len(keep))]
            dropped = len(merged) - len(keep) - len(rest)
            merged = sorted(keep + rest, key=lambda e: e[0])
            out.append(f"(обрізано: {dropped} подій нижчої ваги не показано)")
        for i, (t, src, ph, kind, text, n) in enumerate(merged, 1):
            out.append(f"E{i} · {loc(t)} · `{src}` · {ph} · {kind}{f' ×{n}' if n > 1 else ''} — {text}")
        return "\n".join(out) + "\n"


def state_window(key, state_arg):
    cands = [Path(state_arg)] if state_arg else [WS / ".claude" / "work" / key / "state.md"]
    if not state_arg:
        hist = sorted((WS / ".claude" / "history" / key).glob("r*/state.md"), key=lambda p: int(p.parent.name[1:] or 0))
        cands += list(reversed(hist))
    for p in cands:
        if p.is_file():
            isos = ISO_RE.findall(p.read_text(encoding="utf-8", errors="replace"))
            if isos:
                ts = sorted(datetime.fromisoformat(x.replace("Z", "+00:00")) for x in isos)
                live = "/work/" in str(p)
                return ts[0] - timedelta(minutes=10), (None if live else ts[-1] + timedelta(hours=1)), str(p.relative_to(WS) if p.is_relative_to(WS) else p)
    return None, None, "немає state.md"


def show_at(src, ctx):
    parts = src.split(":")
    if parts[0] == "a":
        hits = list(PROJ.glob(f"*/subagents/agent-{parts[1]}*.jsonl"))
        line = int(parts[2])
    else:
        hits = list(PROJ.glob(f"{parts[0]}*.jsonl"))
        line = int(parts[1]) if len(parts) > 1 else 1
    if len(hits) != 1:
        die(f"REFUSED: {src} matches {len(hits)} transcripts")
    with open(hits[0], encoding="utf-8", errors="replace") as fh:
        for ln, raw in enumerate(fh, 1):
            if ln < line - ctx or ln > line + ctx:
                continue
            try:
                d = json.loads(raw)
            except ValueError:
                continue
            c = (d.get("message") or {}).get("content")
            mark = "▶" if ln == line else " "
            if isinstance(c, str):
                print(f"{mark}{ln} {d.get('type')}: {one(c, 1200)}")
            elif isinstance(c, list):
                for b in c:
                    if not isinstance(b, dict):
                        continue
                    if b.get("type") == "text":
                        print(f"{mark}{ln} {d.get('type')} text: {one(b.get('text', ''), 1200)}")
                    elif b.get("type") == "tool_use":
                        print(f"{mark}{ln} tool_use {b.get('name')}: {one(json.dumps(b.get('input'), ensure_ascii=False), 1200)}")
                    elif b.get("type") == "tool_result":
                        r = b.get("content")
                        print(f"{mark}{ln} tool_result{' ERROR' if b.get('is_error') else ''}: {one(r if isinstance(r, str) else text_of(r), 1500)}")
            elif d.get("type") == "system":
                print(f"{mark}{ln} system {d.get('subtype')}: {one(str(d.get('content', '')), 300)}")


def main():
    args = sys.argv[1:]
    if "--at" in args:
        i = args.index("--at")
        ctx = int(args[args.index("--context") + 1]) if "--context" in args else 2
        return show_at(args[i + 1], ctx)
    if not args or not KEY_RE.match(args[0]):
        die("usage: session-trace.sh <KEY> [--since ISO] [--until ISO] [--state <state.md>] [--all] [--out <file>] · --at <src> [--context N]", 1)
    key = args[0]
    opt = lambda n: args[args.index(n) + 1] if n in args and args.index(n) + 1 < len(args) else None
    since, until, state_src = state_window(key, opt("--state"))
    def iso(flag):
        try:
            dt = datetime.fromisoformat(opt(flag).replace("Z", "+00:00"))
        except ValueError:
            die(f"REFUSED: {flag} needs ISO-8601, like 2026-10-01T09:00:00+03:00")
        return dt if dt.tzinfo else dt.astimezone()  # no offset = local time, as state.md writes it
    if opt("--since"):
        since = iso("--since")
    if opt("--until"):
        until = iso("--until")
    if not PROJ.is_dir():
        die(f"ERROR: no transcript dir {PROJ}")
    tr = Trace(key, since, until, side="--all" in args)
    needle = key.encode()
    for f in sorted(PROJ.glob("*.jsonl"), key=lambda p: p.stat().st_mtime):
        if since and datetime.fromtimestamp(f.stat().st_mtime, timezone.utc) < since:
            continue
        with open(f, "rb") as fh:
            if needle not in fh.read():
                continue
        tr.main_transcript(f)
        tr.subagents(f)
    text = tr.render(state_src)
    out = opt("--out")
    if out:
        Path(out).write_text(text, encoding="utf-8")
        n = sum(1 for e in tr.events if e[3] != "phase")
        print(f"READY: {out} — сесій {len(tr.sessions)} · агентів {len(tr.agents)} · подій {n}")
    else:
        sys.stdout.write(text)


if __name__ == "__main__":
    main()
