"""impl_claims.py — the implementer's `screen: TC<n>` claims against verify's last round.

WHY (2026-11-12, rationale/os-2026-11.md § 8, step 18): the implementer wrote «AC2 — done — screen: TC4», verify then
put `TC4 — FAILED (код)`, and the fix round got only «зробили → побачили»: the author never learned its proof was
wrong, and the pilot's measure («a claim verify broke through the code» ≤ 1 per ticket) was counted by hand.
A claim is false only against `FAILED (код)` — a case FAILED for data or BLOCKED says nothing about the claim.

Used by `check/impl-ledger.sh --verdicts` (the line per false claim + `CLAIMS: <n> false`); the count rides on the
`review done` state line (`· claims:<n>`), which `history.py stats` sums.
"""
import re

ID = r'(AC\s?\d+|[A-Z]{1,3}\d+)'


def last_round(text):
    """The body of the last `## round` section ('' when there is none)."""
    parts = re.split(r'^## round\b', text or "", flags=re.M)
    return parts[-1] if len(parts) > 1 else ""


def failed_code(verify_text):
    """{'TC<n>': note} — the cases verify's last round marked `FAILED (код)`."""
    out = {}
    for l in last_round(verify_text).split("\n"):
        m = re.match(r'\s*-\s*(TC\d+)\s*[—–-]\s*FAILED\s*\(код\)\s*:?\s*(.*)', l)
        if m:
            out[m.group(1)] = m.group(2).strip()
    return out


def claims(impl_text):
    """[(criterion id, 'TC<n>')] — each `screen:` proof of the last round's `### Критерії`."""
    body = last_round(impl_text)
    m = re.search(r'^### Критерії[^\n]*\n(.*?)(?=^### |\Z)', body, re.S | re.M)
    out = []
    for l in (m.group(1) if m else "").split("\n"):
        idm = re.match(r'\s*-\s*' + ID + r'\b', l)
        sm = re.search(r'screen:\s*((?:TC\d+[\s,+і]*)+)', l)
        if idm and sm:
            for tc in re.findall(r'TC\d+', sm.group(1)):
                out.append((re.sub(r'\s', '', idm.group(1)), tc))
    return out


def false_claims(impl_text, verify_text):
    """[(criterion id, 'TC<n>', verify's note)] — a `screen:` claim whose case verify failed through the code."""
    failed = failed_code(verify_text)
    return [(i, tc, failed[tc]) for i, tc in claims(impl_text) if tc in failed]
