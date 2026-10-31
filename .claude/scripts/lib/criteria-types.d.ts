// The acceptance-criteria shapes criteria.ts returns (moved from the removed dev-hud pane, 2026-10-17).

/** How a criterion stands: every scenario passed · one failed · partly · skipped · not judged yet · no scenario covers it. */
export type AcState = 'pass' | 'likely' | 'fail' | 'partial' | 'skipped' | 'open' | 'uncovered' | 'deferred'

/**
 * What the plan does with a ticket criterion (plan.md § Scope, `- AC3 → post-release: …`):
 * proven in this round · left for a later step or ticket · provable only after release · held by
 * every commit (lint, tests) · owned outside the FE · already true before this round (the living spec,
 * a QA check). '' when the plan says nothing about it.
 */
export type AcFate = 'round' | 'later' | 'post-release' | 'every' | 'not-fe' | 'already' | ''

/** A scenario of the spec map that proves a criterion, with verify's judgement of it. */
export type AcScenario = {
  name: string
  /** unit · e2e · check · manual */
  route: string
  /** likely: a PASS verify did not name this scenario by its title — a row found by its words, by the
   * criterion's number, or the round's PASS verdict alone. Not done until a row names it. */
  state: 'pass' | 'likely' | 'fail' | 'partial' | 'skipped' | 'open'
  /** Verify's words after the verdict: why it failed, what was seen. */
  note: string
  /** `AC3*` in the spec map: our reading of the criterion (a threshold, a page list the ticket does not
   * state), with what is ours in it; null for a scenario that proves the criterion as written. */
  reading: string | null
  /**
   * What ticked it: verify's own row · a PASS verdict that did not name it · its unit specs gone green ·
   * a verify row that names only its criterion (`(AC6)`). '' while nothing has. Absent in older state.
   */
  basis?: 'row' | 'loose' | 'verdict' | 'specs' | 'criterion' | ''
  /** Who put it in the map: the ticket's criterion, ours (`own`), the person's decision (`user`). Absent in older state. */
  origin?: 'ticket' | 'own' | 'user'
  /** For ours and the person's: why it is there, where it was decided. */
  why?: string
  /** `★` in the spec map's Route cell: the criterion's one acceptance test. */
  headline?: boolean
  /** The test, short: an e2e test id, a unit spec's file name, a check's command; '' when the map does not say. */
  target?: string
  /** Every criterion it names, the one it stands under first. Absent in older state. */
  parents?: number[]
  /** The map row's full name (`Requirement · Scenario`): one identity for a row drawn under two criteria. */
  key?: string
  /** The criterion it stands under in full: the first live one it names; under the others it is shared. */
  home?: number
  /** An e2e row whose test the person put off (`verify·e2e (test deferred — user, <gate>)`): driven by hand meanwhile. */
  isTestDeferred?: boolean
  /** Screenshots and videos verify took while proving it (`shot:` / `clip:` under its row), relative to work/<KEY>/. */
  shots?: { path: string; caption: string }[]
  clips?: { path: string; caption: string }[]
  /** PLAN_BUDGET on: a `verify·manual` row that is not the ★ — evidence under the criterion, never its FAIL. */
  evidence?: boolean
}

/** Where the criteria files disagree: what the pane and the gate must not paper over. */
export type AcFinding = {
  /** no-fate · unknown-ac · uncovered (plan) · unjudged · loose · orphan (verify) */
  kind: 'no-fate' | 'unknown-ac' | 'uncovered' | 'unjudged' | 'loose' | 'orphan' | 'no-headline' | 'two-headlines' | 'bad-headline' | 'bad-deferral' | 'no-ac' | 'no-test'
  /** One line in Ukrainian, the file's own words quoted. */
  text: string
  /** A verify-side finding (unjudged · loose) while the contract has moved past the last verify round — a
   *  plan or an implement round opened after it. The next verify round owes the row, so it is shown as
   *  «чекає перевірки», not as a disagreement, and is not counted in FINDINGS. */
  pending?: true
  /** unjudged: the scenario as the criteria tree names it, and its route — the pane marks that row «наступний раунд». */
  scenario?: string
  route?: string
}

/** A scenario the ticket did not ask for: one we added (`own`) or one the person decided (`user`). */
export type AcExtra = AcScenario & {
  origin: 'own' | 'user'
  /** Why it is there: the risk it guards, the gate that decided it; '' when the map does not say. */
  why: string
}

/** One acceptance criterion of the ticket. */
export type AcItem = {
  n: number
  text: string
  /** The plan's short title for it (`- AC3 «…» →` in § Scope); '' without one. Absent in older state. */
  title?: string
  state: AcState
  /** For a failed / partial / skipped one: which scenario and why, in a line. */
  note: string
  scenarios: AcScenario[]
  /** Ours and the person's sub-criteria under it (`AC3 · own — …`, `AC3 · user — …`). Absent in older state. */
  children?: AcScenario[]
  fate: AcFate
  /** The plan's words after the fate: the step that owns it, why it waits; '' without one. */
  fateNote: string
  /** The criterion's own unit run (work/<KEY>/ac-runs.md, fe-check.sh ac <n> / suite): green · red · green but a
   * file a row depends on moved since (`stale`, ac-status only). null without a run or without unit rows. Absent in older state. */
  unitRun?: { state: 'pass' | 'fail' | 'stale'; iso: string } | null
}
