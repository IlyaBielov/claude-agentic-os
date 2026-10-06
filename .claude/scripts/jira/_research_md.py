"""The one `## section:` parser of work/<KEY>/research.md (research-write.sh · research-report.sh · jira-ctx-changed.sh).

A block runs from its `## section: <name>` line to the next one; its first line may be the
`_updated: <iso>_` stamp research-write.sh puts there.
"""
import re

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


def stamp(block):
    m = _STAMP.match(block)
    return m.group(1) if m else None


def strip_stamp(block):
    return _STAMP.sub('', block, count=1)
