#!/usr/bin/env bash
# system-doctor.sh — does the Agentic OS still describe ITSELF correctly?
#
# Scripts, skills, agents, workflows, hooks, rules and the hand-maintained map (CLAUDE.md) drift in the
# one direction that is hard to notice: a command is removed, everything that POINTS at it keeps
# working, and the stale pointer only surfaces when somebody follows it. This checks them against disk.
#
# Read-only. 0 tokens. Exit 0 = clean, 1 = findings.
#   system-doctor.sh --map [--check]        # the generated map .claude/MAP.md (see § --map) · --check: 1 when stale
#   system-doctor.sh [--quiet] [--commit]   # --quiet prints only findings · --commit (os-precommit): a
#                                           # machine-local state (§ 9: an MCP server toggled in /mcp) is 🟤
set -uo pipefail
WS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
QUIET=0; COMMIT=0; MAP=0; CHECK=0
for a in "$@"; do case "$a" in --quiet) QUIET=1 ;; --commit) COMMIT=1 ;; --map) MAP=1 ;; --check) CHECK=1 ;; esac; done

# ── --map: the generated map of the OS (.claude/MAP.md) ─────────────────────
# `--map` prints it from the files themselves: per step the SKILL.md, the workflow it launches, the agents
# (the workflow's `agentType:` plus agents the SKILL.md names in backticks), the scripts the SKILL.md names
# (`scripts/…​.(sh|js|py|mjs)`) and the work/<KEY>/ artifacts it names; then the out-of-flow commands, hooks
# (by event, from settings.local.json), mods, rules. `--map --check` exits 1 when .claude/MAP.md differs —
# the main run reports that as 🟠, so the precommit keeps the map fresh: regenerate with
#   bash .claude/scripts/health/system-doctor.sh --map > .claude/MAP.md
if [ "$MAP" = 1 ]; then
python3 - "$WS" "$CHECK" <<'PY'
import os,re,sys,glob,json
WS,CHECK=sys.argv[1],sys.argv[2]=="1"
os.chdir(WS)
def read(p):
    try: return open(p,encoding='utf-8',errors='replace').read()
    except Exception: return ''
AGENTS={os.path.basename(p)[:-3] for p in glob.glob('.claude/agents/*.md')}
SCR=re.compile(r'scripts/([a-z0-9/_.-]+\.(?:sh|js|py|mjs))')
WF=re.compile(r'workflows/([a-z0-9-]+\.js)')
ART=re.compile(r'work/<KEY>/([A-Za-z0-9_.<>-]+\.(?:md|tsv|json))')
def uniq(xs): return list(dict.fromkeys(xs))
def skill_row(name):
    p=f'.claude/skills/{name}/SKILL.md'; t=read(p)
    # a launcher SKILL.md (os-rebuild 3.5) keeps its procedure beside it: its scripts and artifacts count too
    t+=''.join(read(x) for x in sorted(glob.glob(f'.claude/skills/{name}/*.md')) if not x.endswith('/SKILL.md'))
    wfs=uniq(WF.findall(t))
    ag=[]
    for w in wfs: ag+=re.findall(r"agentType:\s*['\"]([a-z-]+)['\"]",read(f'.claude/workflows/{w}'))
    ag+=[a for a in re.findall(r'`([a-z-]+)`',t) if a in AGENTS]
    scr=[s for s in uniq(SCR.findall(t)) if os.path.exists(f'.claude/scripts/{s}')]
    scr=uniq(os.path.basename(s) for s in scr)
    art=uniq(ART.findall(t))
    return p.replace('.claude/',''), ', '.join(wfs) or '—', ', '.join(uniq(ag)) or '—', ', '.join(scr) or '—', ', '.join(art) or '—'
out=['# Agentic OS — карта','',
     'Згенеровано `bash .claude/scripts/health/system-doctor.sh --map > .claude/MAP.md`; руками не правити —',
     'доктор (`--map --check`) тримає файл свіжим. Скрипти й артефакти — ті, що називають SKILL.md і файли поруч із ним.','',
     '| крок | команда | SKILL.md | workflow | агенти | скрипти | артефакти work/<KEY>/ |','|---|---|---|---|---|---|---|']
for n,(step,name) in enumerate([('Research','dev-research'),('Plan','dev-plan'),('Implement','dev-implement'),
                                ('Review','dev-review'),('Push','dev-push'),('Merge','dev-merge')],1):
    s,w,a,sc,ar=skill_row(name)
    out.append(f'| {n} {step} | `/{name}` | {s} | {w} | {a} | {sc} | {ar} |')
out+=['','**Поза потоком**','','| команда | SKILL.md | workflow | агенти | скрипти | артефакти work/<KEY>/ |','|---|---|---|---|---|---|']
for name in ['dev-close','dev-serve','dev-be-serve','dev-figma','dev-retro','dev-sweep','dev-exit']:
    if not os.path.exists(f'.claude/skills/{name}/SKILL.md'): continue
    s,w,a,sc,ar=skill_row(name)
    out.append(f'| `/{name}` | {s} | {w} | {a} | {sc} | {ar} |')
try: H=(json.loads(read('.claude/settings.local.json')).get('hooks') or {})
except Exception: H={}
hk={}
for ev,lst in H.items():
    for m in lst or []:
        for h in m.get('hooks') or []:
            b=os.path.basename(str(h.get('command','')).split()[0]) if h.get('command') else ''
            if b: hk.setdefault(b,[]).append(ev+(f" ({m.get('matcher')})" if m.get('matcher') else ''))
out+=['','**Hooks** (`.claude/hooks/`, wired in `settings.local.json`)','']
for p in sorted(glob.glob('.claude/hooks/*.sh')):
    b=os.path.basename(p); out.append(f"- `{b}` — {'; '.join(hk.get(b,[])) or 'не в settings (frontmatter агента)'}")
out+=['','**Mods** (`.claude/mods/`)','']
for d in sorted(glob.glob('.claude/mods/*/')):
    cmds=sorted({c for f in glob.glob(d+'hooks/*.ts*') for c in re.findall(r"register\(\{\s*name:\s*'([a-z0-9-]+)'",read(f))})
    out.append(f"- `{os.path.basename(d.rstrip('/'))}` — команди: {', '.join('/'+c for c in cmds) or '—'}")
rules=sorted(os.path.basename(p)[:-3] for p in glob.glob('.claude/rules/*.md'))
out+=['','**Rules** (`.claude/rules/`)','',
      '- flow: '+' · '.join(r[5:] for r in rules if r.startswith('flow-')),
      '- code: '+' · '.join(r[5:] for r in rules if r.startswith('code-'))]
other=[r for r in rules if not r.startswith(('flow-','code-'))]
if other: out.append('- інші: '+' · '.join(other))
txt='\n'.join(out)+'\n'
if CHECK:
    sys.exit(0 if read('.claude/MAP.md')==txt else 1)
sys.stdout.write(txt)
PY
exit $?
fi

python3 - "$WS" "$QUIET" "$COMMIT" <<'PY'
import os,re,sys,glob,json
WS,QUIET,COMMIT=sys.argv[1],sys.argv[2]=="1",sys.argv[3]=="1"
C=os.path.join(WS,'.claude')
os.chdir(WS)
def read(p):
    try: return open(p,encoding='utf-8',errors='replace').read()
    except Exception: return ''

# Config surface only — ticket artifacts under work/, grown specs/ and archived rounds under history/
# are OUTPUT, not the system (history/ cites the FE repo's own scripts/: 10 false 🟠 per run before).
# rationale/ holds lesson stories (agents/retro.md § Lesson hygiene) — history, never loaded, not wiring.
def cfg_files():
    out=[]
    for p in glob.glob('.claude/**/*',recursive=True):
        if not os.path.isfile(p): continue
        if any(s in p for s in ('/work/','/specs/','/history/','/rationale/','.doctor-backups','/node_modules/','/attachments/','/.state/')): continue
        if p.endswith(('.md','.sh','.js','.mjs','.cjs','.py','.json')): out.append(p)
    for p in ('CLAUDE.md',): 
        if os.path.exists(p): out.append(p)
    return out
FILES=cfg_files()

skills={os.path.basename(os.path.dirname(p)) for p in glob.glob('.claude/skills/*/SKILL.md')}
# a mod (a plugin folder under skills/) registers its own /<name> command
mods={p.split('/')[2] for p in glob.glob('.claude/skills/*/.claude-plugin/plugin.json')}
# …and a hooks-module mod under .claude/mods/ registers its commands with $.command.register({ name: '…' })
mods|={m for p in glob.glob('.claude/mods/*/hooks/*.ts*')
       for m in re.findall(r"register\(\{\s*name:\s*'([a-z0-9-]+)'", read(p))}
# every script, nested ones too (jira/, perf/, lib/); a `source …/lib/x.sh` names its basename, so it counts
scripts={p for p in glob.glob('.claude/scripts/**/*',recursive=True)
         if os.path.isfile(p) and '__pycache__' not in p and p.endswith(('.sh','.py','.js','.mjs','.cjs'))}
agents={os.path.basename(p)[:-3] for p in glob.glob('.claude/agents/*.md')}
F=[]   # (severity, file, line, message)
def add(sev,f,ln,msg): F.append((sev,f,ln,msg))

# ── 1. every referenced in-system path must resolve ─────────────────────────
# Resolution must try the SKILL ROOT too: a skill's references/*.md says `scripts/foo.sh`
# meaning the skill's own scripts dir. A basename-only check reports 5 false alarms here.
PAT=re.compile(r'(?:\$CLAUDE_PROJECT_DIR/|'+re.escape(WS)+r'/|(?<![\w-]))((?:\.claude/)?(?:skills|scripts|agents|rules|hooks|templates|workflows)/[\w./-]+\.(?:sh|py|mjs|js|md|json))')
HIST=re.compile(r'\b(old|older|removed?|delete[sd]?|dropped|replaced?s?|replaces|supersede[sd]?|rename[sd]?|deprecated|was |formerly|until |pre-\d|no longer|used to|gone)\b',re.I)
# a placeholder in a comment (`.claude/scripts/x.sh`) or a fixture is an example, not wiring
PLACEHOLDER={'x','foo','bar','example','not-in-git-yet'}
for f in FILES:
    if f.endswith(('system-doctor.sh','hooks-contract-test.sh')): continue   # own regexes / test fixtures are not wiring
    d=os.path.dirname(f)
    skillroot=d
    while skillroot and os.path.basename(os.path.dirname(skillroot))!='skills' and skillroot!='.claude':
        nxt=os.path.dirname(skillroot)
        if nxt==skillroot: break
        skillroot=nxt
    L=read(f).splitlines()
    for i,line in enumerate(L,1):
        pctx='\n'.join(L[max(0,i-2):i+1])
        for m in PAT.findall(line):
            r=m[8:] if m.startswith('.claude/') else m
            cands=[os.path.join('.claude',r), m, os.path.join(d,r), os.path.join(skillroot,r) if skillroot else r]
            if any(os.path.exists(c) for c in cands): continue
            if os.path.splitext(os.path.basename(m))[0] in PLACEHOLDER: continue
            if HIST.search(pctx): continue          # a sentence that says it is history is not drift
            add('🟠',f,i,f"path does not resolve: `{m}`")

# ── 2. a /command that no longer exists, still advertised as live ───────────
BUILTIN={'help','clear','exit','config','mcp','artifacts','workflows','tasks','remember','loop','schedule','init','run','compact','resume','review','agents','skill-doctor','model','fast'}
CMD=re.compile(r'(?<![\w])/(dev-[a-z0-9]+(?:-[a-z0-9]+)*)(?![\w*-])')
for f in FILES:
    LINES=read(f).splitlines()
    for i,line in enumerate(LINES,1):
        # a history marker may wrap onto the neighbouring line — judge the sentence, not the line
        ctx='\n'.join(LINES[max(0,i-2):i+1])
        for c in CMD.findall(line):
            if c in skills or c in mods or c in BUILTIN: continue
            if HIST.search(ctx): continue
            if f.endswith('system-doctor.sh'): continue
            # A stale COMMENT is documentation drift. A stale string inside echo/printf/a heredoc is
            # emitted to the user at runtime — that is the one that actually misleads somebody.
            emitted = f.endswith('.sh') and re.search(r'\b(echo|printf|cat\s*<<)\b', line) and not line.lstrip().startswith('#')
            if emitted:
                add('🔴',f,i,f"`/{c}` no longer exists but this line EMITS it to the user at runtime")
            elif f.endswith(('.sh','.py','.js','.mjs')):
                add('🟠',f,i,f"`/{c}` no longer exists — stale reference in a script comment")
            else:
                add('🟠',f,i,f"`/{c}` is referenced as a live command but no skill exists")

# ── 3. orphans: present but nothing in the system points at them ───────────
blob={f:read(f) for f in FILES}
for s in sorted(scripts):
    b=os.path.basename(s)
    if any(b in t for f,t in blob.items() if f!=s): continue
    add('🟤',s,0,"script exists but nothing in the system references it (dead weight, or a missing wire-up)")
for a in sorted(agents):
    if any(re.search(rf'\b{re.escape(a)}\b',t) for f,t in blob.items() if not f.endswith(f'agents/{a}.md')): continue
    add('🟤',f'.claude/agents/{a}.md',0,"agent exists but nothing references it")

# ── 4. load-bearing invariants (CLAUDE.md calls these the four rules) ──────
PHASES=['dev-research','dev-plan','dev-implement','dev-review','dev-push','dev-merge']   # the six steps (2026-10-17)
PROACTIVE=['dev-serve','dev-figma']   # dev-be-serve: the person's call only (2026-10-19)
# Since 2026-09-08 a phase is launched from the user's pick in the ▸ Next selector (Skill tool), so the
# flag that used to be the permission would make that pick a dead end; the permission is now
# hooks/phase-launch-guard.sh (PreToolUse Skill) — and it must be WIRED, or every phase is model-chainable.
for s in PHASES+['dev-close','dev-retro']:
    p=f'.claude/skills/{s}/SKILL.md'
    if not os.path.exists(p): add('🔴',p,0,"phase command is MISSING"); continue
    t=read(p); fm=t.split('---')[1] if t.startswith('---') else ''
    if 'disable-model-invocation: true' in fm:
        add('🔴',p,0,"phase command carries `disable-model-invocation: true` — the ▸ Next selector launches phases via the Skill tool since 2026-09-08, so this flag turns the user's «Далі» pick into a dead end (the permission is hooks/phase-launch-guard.sh now)")
    if '▸ Next' not in t and 'Далі' not in t and '§ The selector' not in t and 'AskUserQuestion' not in t:
        add('🟠',p,0,"phase command never mentions the closing selector (§ The selector · `Далі`) — it will end as a bare STOP and the user has to type the next command")
try:
    _pre=json.load(open('.claude/settings.local.json')).get('hooks',{}).get('PreToolUse',[])
    _wired=any('Skill' in (h.get('matcher') or '') and any('phase-launch-guard.sh' in (x.get('command') or '') for x in h.get('hooks',[])) for h in _pre)
except Exception: _wired=False
if not _wired:
    add('🔴','.claude/settings.local.json',0,"hooks/phase-launch-guard.sh is not wired as a PreToolUse `Skill` hook — with the phase commands model-invocable, nothing stops an agent from chaining phases without a human pick")
GATED=['dev-research','dev-plan','dev-implement','dev-review','dev-push','dev-merge','dev-close','dev-retro']
for s in GATED:
    p=f'.claude/skills/{s}/SKILL.md'
    if os.path.exists(p) and 'AskUserQuestion' not in read(p):
        add('🟠',p,0,"gated command never names `AskUserQuestion` — its 🔒 will come out as a prose question, not the selector (rules/flow-phase-report.md § The selector)")
for s in PROACTIVE:
    p=f'.claude/skills/{s}/SKILL.md'
    if not os.path.exists(p): add('🟠',p,0,"environment command is MISSING"); continue
    t=read(p); fm=t.split('---')[1] if t.startswith('---') else ''
    if 'disable-model-invocation: true' in fm:
        add('🟠',p,0,"environment command is marked `disable-model-invocation` — it is meant to be model-invocable so Claude fixes the environment instead of asking")
    if 'PROACTIVELY' not in fm:
        add('🟤',p,0,"environment command's description lacks `Use PROACTIVELY` — the model will ask instead of acting")

# ── 4b. an advertised command must be ON — a skill present on disk but `skillOverrides: off` in
# settings.local.json is invisible to the user, so every `/dev-<name>` CLAUDE.md advertises for it is a lie
try: overrides=json.load(open('.claude/settings.local.json')).get('skillOverrides',{}) or {}
except Exception: overrides={}
off={k for k,v in overrides.items() if v=='off'}
cm=read('CLAUDE.md')
for k in sorted(off):
    if not os.path.isdir(f'.claude/skills/{k}'):
        add('🟤','.claude/settings.local.json',0,f"skillOverrides turns off `{k}`, a skill that no longer exists — stale entry")
    elif re.search(rf'(?<![\w-])/{re.escape(k)}(?![\w-])',cm):
        add('🟠','CLAUDE.md',0,f"advertises `/{k}` but settings.local.json has `skillOverrides: {k}: off` — either enable it or drop it from the map")

# ── 5. hooks + statusline wired in settings.local.json must exist ───────────────
sj='.claude/settings.local.json'
if os.path.exists(sj):
    for m in re.findall(r'"([^"]*\.(?:sh|py|js|mjs))"',read(sj)):
        p=m.replace('$CLAUDE_PROJECT_DIR/','').replace(WS+'/','')
        if not os.path.exists(p): add('🔴',sj,0,f"settings.local.json wires `{m}` which does not exist")

# ── 6. workflow references must resolve ──────────────────────────────────
wf={os.path.basename(p)[:-3] for p in glob.glob('.claude/workflows/*.js')}
for f in FILES:
    for i,line in enumerate(read(f).splitlines(),1):
        for m in re.findall(r"Workflow\(\{\s*name:\s*['\"]([\w-]+)['\"]",line):
            add('🟠',f,i,f"`Workflow({{name:'{m}'}})` — named workflows are not registered here; use `scriptPath`")
# ── 7. a skill that is referenced but does not exist ──────────────────────
# Found the `figma-design-to-code` class: the Figma MCP renamed its skills, and rules/flow-figma.md,
# agents/implementer.md and skills/dev-figma/SKILL.md all still demanded the old name as a
# "hard prerequisite" — following it was a guaranteed dead end.
SKILLREF=[r'the\s+`([a-z][a-z0-9-]{3,})`\s+skill', r'`skills/([a-z][a-z0-9-]+)/', r'\bskill\s+`([a-z][a-z0-9-]{3,})`', r'skill://[a-z-]+/([a-z][a-z0-9-]{3,})/']
# skills served by an MCP server or shipped with the CLI are not in .claude/skills — allow-list them
# (only skills that exist TODAY: an entry kept for a removed skill silences exactly the stale pointer this
# check exists to catch; skills living in .claude/skills are found on disk and need no entry here)
EXTERNAL_SKILLS={'artifact-design','artifact-capabilities','artifact-diagramming','dataviz','workflow-authoring',
 'claude-api','code-review','security-review','simplify','update-config','init','run','loop','schedule',
 'review-panel','figma-use','figma-generate-design','figma-generate-library','figma-code-connect','figma-use-figjam'}
for f in FILES:
    if f.endswith('system-doctor.sh'): continue
    L=read(f).splitlines()
    for i,line in enumerate(L,1):
        ctx='\n'.join(L[max(0,i-2):i+1])
        for pat in SKILLREF:
            for m in re.findall(pat,line):
                if m in skills or m in mods or m in EXTERNAL_SKILLS: continue  # a mod is a skill-dir plugin too
                if HIST.search(ctx): continue
                add('🟠',f,i,f"refers to a `{m}` skill that exists neither in .claude/skills nor on the allow-list of external ones")

# ── 8. the auto-memory stays an index, not a second CLAUDE.md ──
# All 🟤: the memory is local and untracked — it must never block an OS commit (os-precommit blocks 🔴/🟠).
# MEMORY.md is loaded into EVERY session; it grows one line per lesson and nobody prunes it unless told.
# Budgets: index ≤ 8 KB, a line ≤ 200 chars, one memory ≤ 6 KB; every index line resolves; every file is indexed.
MEM=os.path.expanduser('~/.claude/projects/'+re.sub(r'[^A-Za-z0-9]','-',WS)+'/memory')
if os.path.isdir(MEM):
    idxp=os.path.join(MEM,'MEMORY.md'); idx=read(idxp) if os.path.exists(idxp) else ''
    mi='memory/MEMORY.md'
    if len(idx)>8000: add('🟤',mi,0,f"index is {len(idx)} chars (budget 8000) — merge or drop memories; it loads every session")
    for i,line in enumerate(idx.splitlines(),1):
        if len(line)>200: add('🟤',mi,i,f"index line is {len(line)} chars (budget 200) — the hook belongs in the file, not the index")
    linked=set(re.findall(r'\]\(([^)]+\.md)\)',idx))
    for l in sorted(linked):
        if not os.path.exists(os.path.join(MEM,l)): add('🟤',mi,0,f"index points at missing {l}")
    names=set()
    for p in sorted(glob.glob(os.path.join(MEM,'*.md'))):
        b=os.path.basename(p)
        if b=='MEMORY.md': continue
        t=read(p); m=re.search(r'^name:\s*(\S+)',t,re.M)
        if m: names.add(m.group(1))
        if b not in linked: add('🟤','memory/'+b,0,"memory file not in MEMORY.md — index it or delete it")
        if len(t)>6000: add('🟤','memory/'+b,0,f"{len(t)} chars (budget 6000) — keep the lesson, cut the history")
    for p in sorted(glob.glob(os.path.join(MEM,'*.md'))):
        for l in set(re.findall(r'\[\[([^\]]+)\]\]',read(p))):
            if l not in names: add('🟤','memory/'+os.path.basename(p),0,f"[[{l}]] names no memory (renamed or merged?)")

# ── 9. an MCP server the system advertises must be configured AND enabled ──
# The agents/rules call `mcp__<server>__*` tools; a server that is gone from ~/.claude.json (or sits in
# this project's disabledMcpServers) does not error — its tools silently vanish and the agent falls
# back to guessing (rules/flow-dev-db.md: the mongodb read-back is the real casualty). Key-scoped reads
# only: server NAMES and scope, never a server's env / headers / args.
ADV={}
for f in ['CLAUDE.md']+[p for p in FILES if p.startswith(('.claude/agents/','.claude/rules/','.claude/skills/'))]:
    for i,line in enumerate(read(f).splitlines(),1):
        for m in re.findall(r'mcp__([A-Za-z0-9-]+?)__',line):
            if m.startswith('claude_ai_'): continue      # claude.ai connectors: account-level, not ~/.claude.json
            ADV.setdefault(m,(f,i))
CJ=os.path.expanduser('~/.claude.json')
try: cj=json.load(open(CJ,encoding='utf-8'))
except Exception: cj=None
if ADV and cj is None:
    add('🟠','~/.claude.json',0,f"unreadable — cannot confirm the advertised MCP servers ({', '.join(sorted(ADV))})")
elif cj is not None:
    proj=(cj.get('projects') or {}).get(WS) or {}
    have={n:'user' for n in (cj.get('mcpServers') or {})}
    have.update({n:'local' for n in (proj.get('mcpServers') or {})})
    if os.path.exists('.mcp.json'):
        try: have.update({n:'project' for n in (json.load(open('.mcp.json')).get('mcpServers') or {})})
        except Exception: pass
    off=set(proj.get('disabledMcpServers') or [])
    for name,(f,i) in sorted(ADV.items()):
        if name not in have:
            add('🟤' if COMMIT else '🔴',f,i,f"advertises the `{name}` MCP server, which is configured nowhere (~/.claude.json user/local, .mcp.json) — `claude mcp add {name} …`")
        elif name in off:
            add('🟤' if COMMIT else '🔴',f,i,f"advertises the `{name}` MCP server ({have[name]} scope), but it is in this project's disabledMcpServers — re-enable it in /mcp")
    MCP_OK=sorted(n for n in ADV if n in have and n not in off)

# ── 10. a fact restated in prose must agree with the script that enforces it ──
# Sections 1–9 prove a pointer resolves; none proves two copies of one fact agree. The phase facts are
# restated in CLAUDE.md, rules and every SKILL.md, and drift silently (flow-phase-report.md kept `verify ·
# review` for a day after review moved before verify). Owners: the token list → state-log.sh `TOKENS=`,
# the phase-command set → phase-launch-guard.sh `PHASES`, step numbers → CLAUDE.md § The ticket flow.
# A restatement that disagrees is 🔴: the model reads it at the phase it governs.
SL=read('.claude/scripts/ticket/state-log.sh'); m=re.search(r'^TOKENS="([^"]+)"',SL,re.M)
TOK=m.group(1).split() if m else []
PG=read('.claude/hooks/phase-launch-guard.sh'); m=re.search(r'PHASES\s*=\s*\{([^}]*)\}',PG)
PHASES=set(re.findall(r'"(dev-[a-z0-9-]+)"',m.group(1))) if m else set()
if not TOK: add('🔴','.claude/scripts/ticket/state-log.sh',0,"no `TOKENS=\"…\"` line — the token owner moved; teach system-doctor § 10 where")
if not PHASES: add('🔴','.claude/hooks/phase-launch-guard.sh',0,"no `PHASES = {…}` set — the phase-command owner moved; teach system-doctor § 10 where")
MD=[p for p in FILES if p.endswith('.md')]
def lineno(t,off): return t.count('\n',0,off)+1
if TOK:
    alt='|'.join(re.escape(t) for t in sorted(TOK,key=len,reverse=True))
    RUN=re.compile(rf'(?<![\w-])(?:{alt})(?:\s*·\s*(?:{alt})(?![\w-])){{5,}}')
    for f in MD:
        t=read(f)
        for r in RUN.finditer(t):
            seq=[s.strip() for s in r.group(0).split('·')]
            it=iter(TOK)
            if not all(s in it for s in seq):   # an in-order slice is fine; a wrong order or a stray token is not
                add('🔴',f,lineno(t,r.start()),f"token list `{' · '.join(seq)}` ≠ state-log.sh TOKENS `{' · '.join(TOK)}`")
if PHASES:
    RUNC=re.compile(r'dev-research(?:\s*·\s*[a-z][a-z0-9-]*){5,}')
    for f in MD:
        t=read(f)
        for r in RUNC.finditer(t):
            got={('dev-'+s.strip()) if not s.strip().startswith('dev-') else s.strip() for s in r.group(0).split('·')}
            # an unknown command is always drift; a missing one only in a run that claims the full list
            if (got-PHASES) or (len(got)>=len(PHASES)-1 and PHASES-got):
                add('🔴',f,lineno(t,r.start()),f"phase-command list differs from phase-launch-guard.sh PHASES: missing {sorted(PHASES-got) or '—'} · extra {sorted(got-PHASES) or '—'}")
ROW=re.compile(r'^\|\s*(\d+)\s*\|\s*`/(dev-[a-z0-9-]+)`\s*\|\s*([^|]+?)\s*\|[^|]*\|\s*([^|]*)\|',re.M)
CM=read('CLAUDE.md'); FLOW={}
for r in ROW.finditer(CM):
    n,cmd,step,toks=int(r.group(1)),r.group(2),r.group(3),re.findall(r'`([a-z-]+)`',r.group(4))
    FLOW[cmd]=(n,step,lineno(CM,r.start()))
    if PHASES and cmd not in PHASES: add('🔴','CLAUDE.md',FLOW[cmd][2],f"ticket-flow row `/{cmd}` is not in phase-launch-guard.sh PHASES — its launch would pass unguarded")
    for x in toks:
        if TOK and x not in TOK: add('🔴','CLAUDE.md',FLOW[cmd][2],f"ticket-flow row `/{cmd}` names token `{x}`, which state-log.sh refuses")
if FLOW:
    total=max(n for n,_,_ in FLOW.values())
    for cmd,(n,step,ln) in FLOW.items():
        sk=f'.claude/skills/{cmd}/SKILL.md'; t=read(sk)
        for s in re.finditer(r'Step (\d+) of (\d+)',t):
            if (int(s.group(1)),int(s.group(2)))!=(n,total):
                add('🔴',sk,lineno(t,s.start()),f"says `Step {s.group(1)} of {s.group(2)}`, CLAUDE.md § The ticket flow says step {n} of {total}")
    PR='.claude/rules/flow-phase-report.md'; t=read(PR); byn={n:step for n,step,_ in FLOW.values()}
    for r in re.finditer(r'^\|\s*(\d+)\s*\|\s*([A-Za-z][A-Za-z &-]*?)\s*\|',t,re.M):
        n=int(r.group(1))
        if n in byn and r.group(2)!=re.sub(r'\s*\(.*\)$','',byn[n]):   # `Specs (RED)` ≡ `Specs`
            add('🔴',PR,lineno(t,r.start()),f"gate table step {n} = `{r.group(2)}`, CLAUDE.md § The ticket flow says `{byn[n]}`")

# ── 11. instruction files stay under a byte budget ─────────────────────────
# Every byte of an agent / skill / rule / CLAUDE.md is read on every run of it, and adherence drops as
# the text grows (planner.md 13.8 → 30.3 KB in 10 days stayed the top friction file). Over budget is
# 🟤 housekeeping — it never blocks a commit; the retro proposes a `consolidate` lesson for it.
# Budgets sit just above the healthy files of each kind, so only the real outliers trip. Per-file
# overrides go in BUDGET_FILE.
BUDGET_KIND={'.claude/agents/':23000,'.claude/skills/':25000,'.claude/rules/':20000,'CLAUDE.md':24000}
BUDGET_FILE={}
for f in sorted(set(['CLAUDE.md']+glob.glob('.claude/agents/*.md')+glob.glob('.claude/skills/*/SKILL.md')+glob.glob('.claude/rules/*.md'))):
    lim=BUDGET_FILE.get(f) or next((v for k,v in BUDGET_KIND.items() if f.startswith(k) or f==k),None)
    if not lim: continue
    n=len(read(f).encode('utf-8'))
    if n>lim: add('🟤',f,0,f"over budget: {n} B > {lim} B (+{n-lim}) — consolidate: cut stories to .claude/rationale/, merge duplicates, drop what a script enforces")

# ── 12. the generated map (.claude/MAP.md) matches the files ───────────────
import subprocess
if subprocess.run(['bash',os.path.join(C,'scripts','health','system-doctor.sh'),'--map','--check']).returncode!=0:
    add('🟠','.claude/MAP.md',0,"stale or missing — regenerate: bash .claude/scripts/health/system-doctor.sh --map > .claude/MAP.md")

order={'🔴':0,'🟠':1,'🟤':2}
F.sort(key=lambda x:(order.get(x[0],9),x[1],x[2]))
for sev,f,ln,msg in F:
    print(f"{sev} {f}{':'+str(ln) if ln else ''}  {msg}")

if not QUIET:
    print()
    print(f"inventory: {len(skills)} skills · {len(mods)} mods · {len(scripts)} scripts · {len(agents)} agents · {len(wf)} workflows")
    if 'MCP_OK' in globals(): print(f"mcp: {len(MCP_OK)}/{len(ADV)} advertised servers configured + enabled ({', '.join(MCP_OK) or '—'})")
n=sum(1 for s,_,_,_ in F if s=='🔴'); m=sum(1 for s,_,_,_ in F if s=='🟠')
print(f"findings: {len(F)}  ({n} 🔴 runtime-reaching · {m} 🟠 doc/pointer · {len(F)-n-m} 🟤 housekeeping)")
sys.exit(1 if F else 0)
PY
