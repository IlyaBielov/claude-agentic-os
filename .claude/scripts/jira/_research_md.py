"""The one `## section:` parser of work/<KEY>/research.md (research-write.sh · research-report.sh), and the fact
hashes that decide whether the `overall` verdict is rewritten (research-report.sh --changed / its stamp).

A block runs from its `## section: <name>` line to the next one; its first line may be the
`_updated: <iso>_` stamp research-write.sh puts there.
"""
import hashlib, os, re
from datetime import datetime

_FM = re.compile(r'\A---\n.*?\n---\n', re.S)
_BLOCK = re.compile(r'^## section: ([^\n]+)\n(.*?)(?=^## section: |\Z)', re.S | re.M)
_STAMP = re.compile(r'\A_updated: (\S+)_\n?\n?')


def load(path):
    try:
        return open(path, encoding="utf-8").read()
    except FileNotFoundError:
        return ""


def parse(raw):
    """→ (blocks {name: body incl. stamp}, names in first-seen order). A repeated name: the last one wins."""
    blocks, order = {}, []
    for m in _BLOCK.finditer(_FM.sub('', raw, count=1)):
        name = m.group(1).strip()
        if name not in blocks:
            order.append(name)
        blocks[name] = m.group(2).strip("\n")
    return blocks, order


def strip_stamp(block):
    return _STAMP.sub('', block, count=1)


# ── fact hashes — `overall` is an opinion ABOUT git.md · § slack-sweep · § digest; facts identical to the run
# that produced it → the opinion stands and costs nothing (an unconditional rewrite is a model generation on
# every cached resume). Folded in from jira-ctx-changed.sh 2026-11-04.
# Volatile keys carry a fresh ISO stamp on every run; hashed raw, every fact would look moved.
# `setup:` is derived (decision + branch, both hashed) and gains the slug only once ticket.md exists — the first
# run's git-context races the fetch, so hashed raw it flipped `overall` on the second run (2026-11-04).
VOLATILE = re.compile(rb'^(generated|searched|fetched|scanned|refreshed|stamped|updated|now|setup):')

def digest(lines):
    return hashlib.sha1(b"".join(l + b"\n" for l in lines)).hexdigest()[:12]

def split_lines(data):
    lines = data.split(b"\n")
    if lines[-1] == b"": lines.pop()
    return lines

def file_hash(path):
    # Only the leading `---` frontmatter block is filtered — a body line starting with one of the words stays.
    try: data = open(path, "rb").read()
    except FileNotFoundError: return "-"
    out, fm = [], False
    for i, ln in enumerate(split_lines(data)):
        if i == 0 and ln == b"---": fm = True; out.append(ln); continue
        if fm and ln == b"---": fm = False; out.append(ln); continue
        if fm and VOLATILE.search(ln): continue
        out.append(ln)
    return digest(out)

PROD_ERR = "### Прод-помилки".encode("utf-8")
DEPLOYS = "### Деплої".encode("utf-8")
CODE_SPAN = re.compile(rb'`[^`]+`')
# A mention line is `- [~ ]<date> · <channel> · **<who>**: <jira-slack's paraphrase>`; the paraphrase is reworded on
# every sweep (2026-11-04: same 3 messages, new wording → `overall` regenerated on a fast path). Who · when · where
# is the fact; a new message is a new line. The `~ ` (found by the feature's name) is part of the prefix — without
# it every name-search hit was hashed raw (ISTL-7920, the same announcement reworded → `overall` rewritten).
MENTION = re.compile(r'^- (~ )?\d{4}-\d{2}-\d{2} · .*?\*\*[^*]+\*\*'.encode("utf-8"))
# A deploy line: `- <date> · DEV|PRODUCTION · <service> …`; which versions the agent lists and how it words the
# rest varies run to run. A new deploy is a new date · environment · service.
DEPLOY = re.compile(r'^- \d{4}-\d{2}-\d{2} · [^·]+· [^·`]+'.encode("utf-8"))
# The sweep's own counters (how many raw hits, threads opened, the query wording) move without a new fact.
COUNTERS = re.compile(rb'^(results|threads|queries):')

def stable(lines):
    # The slack-sweep's `### Прод-помилки` block restates a Datadog digest whose counts move every
    # day; hashed raw, the overall verdict would regenerate on every daily refresh. Inside it
    # only WHICH endpoint fails with WHICH code is a fact (its backticked spans); counts, clients,
    # p50 and the report date are not.
    out, block = [], b""
    for l in lines:
        if COUNTERS.match(l): continue
        if l.startswith(b"#"):
            block = PROD_ERR if l.startswith(PROD_ERR) else DEPLOYS if l.startswith(DEPLOYS) else l
            out.append(block); continue
        if block == PROD_ERR: out.append(b" ".join(CODE_SPAN.findall(l))); continue
        m = (DEPLOY if block == DEPLOYS else MENTION).match(l)
        out.append(m.group(0).rstrip() if m else l)
    return out


def ctx_hashes(work, blocks):
    """→ {git, slack, digest} short hashes of the facts `overall` synthesises."""
    def section_hash(name):
        # A section has no frontmatter of its own: volatile lines are dropped wherever they sit.
        if name not in blocks: return "-"
        body = strip_stamp(blocks[name]).rstrip("\n").encode("utf-8")
        return digest(stable([l for l in split_lines(body + b"\n") if not VOLATILE.search(l)]))
    return {"git": file_hash(os.path.join(work, "git.md")),
            "slack": section_hash("slack-sweep"),
            "digest": section_hash("digest")}


def ctx_stamped(work):
    was = {}
    try:
        for ln in open(os.path.join(work, ".ctx-hashes"), encoding="utf-8"):
            p = ln.split()
            if len(p) >= 2 and p[0] not in was: was[p[0]] = p[1]
    except FileNotFoundError:
        pass
    return was


def ctx_stamp(work, now):
    # tmp + rename: a reader (--changed in a parallel run) never sees a half-written stamp
    path = os.path.join(work, ".ctx-hashes")
    tmp = f"{path}.{os.getpid()}.tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(f"git {now['git']}\nslack {now['slack']}\ndigest {now['digest']}\n"
                f"stamped {datetime.now().astimezone().isoformat(timespec='seconds')}\n")
    os.replace(tmp, path)
