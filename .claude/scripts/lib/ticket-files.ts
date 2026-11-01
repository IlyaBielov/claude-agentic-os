// Which files that moved between a judged tree and now are the TICKET's change — read by ship-preflight.sh
// (the files the review never saw), so a fast-forward of main never reads as unreviewed ticket code.
// No base is recorded next to a judged tree, and origin/main moves under the ticket (a fast-forward before the
// push, a rebase): a file main changed would otherwise reopen every row on it. Two questions, from git alone:
//   mainText — was the file's text in the judged tree one main's own history had? (a fix that REVERTS a ticket
//              edit to main's text drops the file from today's diff, yet the behavior moved);
//   mainOnly — is everything that changed in the file since the judged tree exactly a change main made?
//              (main and the ticket both edit the file: the ticket's hunks are unchanged, main's moved).
import { execFileSync } from 'node:child_process'

type Git = (...args: string[]) => string
const ZERO = '0'.repeat(40)

export function ticketFiles(git: Git, base: string) {
  const textSeen = new Map<string, boolean>()
  const onlySeen = new Map<string, boolean>()
  const pid = (diff: string): string => diff.trim() === ''
    ? ''
    : (execFileSync('git', ['patch-id', '--stable'], { input: diff, encoding: 'utf8', stdio: ['pipe', 'pipe', 'ignore'] }).split(' ')[0] ?? '')
  // the file's text in `tree` is a blob main's first-parent history had (a file absent there: main added or deleted it)
  const mainText = (tree: string, f: string): boolean => {
    const k = `${tree}:${f}`
    if (!textSeen.has(k)) {
      let v = true
      try {
        let blob = ZERO
        try { blob = git('rev-parse', `${tree}:${f}`).trim() } catch { blob = ZERO }
        v = git('log', '-n', '50', '--first-parent', '-m', '--format=', '--raw', '--no-abbrev', base, '--', f).split('\n')
          // a file absent from the judged tree is main's only when main deleted it (its new side is zero); main
          // adding it later is mainOnly's case — matching the zero OLD side would call every restored file main's
          .some(l => { const p = l.trim().split(/\s+/); return blob === ZERO ? p[3] === ZERO : (p[2] === blob || p[3] === blob) })
      } catch { v = true }
      textSeen.set(k, v)
    }
    return textSeen.get(k) ?? true
  }
  // the diff tree → now of the file equals, hunk for hunk (patch-id ignores line numbers), a diff main made from one
  // of its own earlier versions of the file to the base: main moved, the ticket's hunks did not
  const mainOnly = (tree: string, now: string, f: string): boolean => {
    const k = `${tree}:${now}:${f}`
    if (!onlySeen.has(k)) {
      let v = false
      try {
        const want = pid(git('diff', '-U0', tree, now, '--', f))
        if (want !== '') {
          for (const c of git('log', '-n', '30', '--first-parent', '--format=%H', base, '--', f).split('\n').filter(Boolean)) {
            try { if (pid(git('diff', '-U0', `${c}^`, base, '--', f)) === want) { v = true; break } } catch { /* a root commit */ }
          }
        }
      } catch { v = false }
      onlySeen.set(k, v)
    }
    return onlySeen.get(k) ?? false
  }
  return { mainText, mainOnly, ZERO }
}

// CLI (ship-preflight.sh): `node ticket-files.ts <worktree> <from tree> <to tree> <file>…` → the files whose change
// between the two trees is NOT main's own (a fast-forward of origin/main under the ticket moves only main's hunks)
if (process.argv[1]?.endsWith('ticket-files.ts') && process.argv.length > 5) {
  const [wt = '', from = '', to = '', ...files] = process.argv.slice(2)
  const git = (...args: string[]) => execFileSync('git', ['-C', wt, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
  let base = ''
  try { base = git('merge-base', 'origin/main', 'HEAD').trim() } catch { base = '' }
  const tf = ticketFiles(git, base)
  for (const f of files) if (base === '' || !tf.mainOnly(from, to, f)) console.log(f)
}
