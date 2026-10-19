# {{KEY}} — {{SUMMARY}}

> **FE report for the team** (QA · BE · PM). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **{{DATE}}** · PR {{PR_MD}} → `dev` · branch `{{BRANCH}}` · commit `{{COMMIT}}`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
_**fill:** the problem this ticket solves and the shape of the fix, in product terms — what a
user or a tester would notice. Not implementation detail, not a file list (that's below)._

## Why it was built this way
_**fill:** the decisions worth knowing, each with its reason — the constraint that forced it, the
alternative that was rejected and why. This is the section that stops the next person redoing a
debate that already happened. Write the reasoning, not the tooling used to reach it._

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
_**fill:** `None.` — or a checkbox per item._

## Behaviour for the user
_**fill:** what behaves differently, including edge and error states. "None — internal only" for
pure refactors/infra._

## Visual changes
_**fill:** screens and states touched, with the Figma frame link. "None" for non-visual tickets._

## Risk & regressions
_**fill:** blast radius, what could break and where, feature flags involved, back-compat concerns._

## How to verify
_**fill:** concrete steps on `dev` — the account/role to log in as, the data needed, what to look
for. Plus unit-suite status and any console/a11y check that matters._

## Context for whoever picks this up next
_**fill:** the orientation another engineer (or another Claude) needs to work on this cold — the
invariants that must hold and the traps that cost time here (the entry points are generated in
`## Entry points` below — do not list them again).
Describe the CODE and the DOMAIN, never the tooling or the process used to produce this document._

## Entry points
{{ENTRY_POINTS}}

## Files changed
{{FILES}}

<details><summary>diffstat</summary>

```
{{DIFFSTAT}}
```
</details>
