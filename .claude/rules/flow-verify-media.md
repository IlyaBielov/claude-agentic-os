---
name: verify-media
description: The screenshots and videos the verify agent takes while it drives a criterion in the browser — where they go, how a verify.md row names them, how the cockpit's AC reader links them. Read by the verify agent; loads on verify.md.
paths:
  - "**/work/*/verify.md"
---

# Verify media — what the person sees under each criterion

The cockpit's AC reader shows a fold `▣ знімки 2 · відео 1 ▸` under a criterion whose rows carry media;
opened, one captioned link a line — a click opens the file (JediTerm draws no pictures; the mod API draws them in kitty / Ghostty / iTerm2 only). The media is
the person's look at the work, never proof: the verdict stays the row's words, and a row without media is
as done as one with it.

## What to take

- **Only rows driven in the running app** (`verify·manual`, `verify·e2e` while you drive it by hand). A
  `check` row, a grep, a unit row, a row the e2e leg ticked — nothing.
- **A screenshot per row** — the state that proves it (or, on a FAILED row, the wrong state), the viewport
  only; `--full-page` only when the proof is below the fold. Several moments → several shots.
- **A video per row**, actions annotated. Rows driven in one take (one flow proves both) name the same
  video. No `--cursor` (it paces every action by 800 ms).
- Near the turn cap (verify.md § Reserve the last ~5 turns) the verdict comes first: skip the media.

## How — two Bash calls per row, not five

Files are named by the ROW, never by a criterion number (verify.md rows do not carry one, and a guessed
`ac<n>` mislabels): `<k>` = the row's `k` in `ac-ledger.sh <KEY> rows` (its place among the round's driven rows,
stable while drivers record in parallel); `<i>` = the shot under it. `<session>` = the driver's own (`<KEY>-<group>`).
`D=/home/ilya/WebstormProjects/ispeedtolead/.claude/work/<KEY>/screens/r<N>` (`mkdir -p` it once).
`--size` keeps the viewport's aspect — `1280x720` for the 1920×1080 profile; a phone row `resize`s FIRST and
then starts with the viewport itself (`375x667`). A resize after `video-start`, or another ratio, pads the take
with grey.

```bash
# before the row's first action
playwright-cli -s=<session> video-start $D/row<k>.webm --size 1280x720 && playwright-cli -s=<session> video-show-actions
# … drive and assert as always; at the proving state, chained onto the assertion's call
playwright-cli -s=<session> screenshot --filename $D/row<k>-<i>.png
# after the row's last action — and BEFORE record: the .webm is written only now
playwright-cli -s=<session> video-stop
```

A video still recording when you are cut off is lost, not harmful — never spend a turn saving it.

`record` checks the lines (`lib/verify-round.ts`): a path is kept relative to `work/<KEY>/` (an absolute one is
cut), and a line is dropped with a 🟠 when its file is not in this round's `screens/r<N>/`, has the wrong
type, or does not exist yet — an earlier round's picture under a re-check would show a PASS this round never
saw. A row driven by hand with no `clip:` gets a 🔵: record that row again with its clip line (a re-record
with the same verdict keeps the shots it had).

## How a row names them

Sub-lines under the row, paths relative to `work/<KEY>/` (`lib/criteria.ts` reads them; `board.sh` drops a
path whose file is gone):

```markdown
- [x] <scenario title> — PASS: …
  shot: screens/r2/row3-1.png — Дописав «austin» до «aus»: панель не зникла, підказки оновились на місці
  shot: screens/r2/row3-2.png — Натиснув Escape: панель закрилась, набраний текст лишився в полі
  clip: screens/r2/row3.webm — Набираю «aus» по літері → панель не блимає → Escape закриває її
```

One file a line, then ` — ` and its caption. The reader lists them folded under the criterion, one link a
line, and the caption is how the person picks one without opening them all — so it is written for someone
who did not watch:
- **What was done → what is seen**, one Ukrainian sentence (≤ 120 characters, the reader wraps it). A
  video: its steps in order, joined by `→`.
- **The screen's words, not the code's:** поле пошуку, панель підказок, рядок «Recent», кнопка Search — never
  DOM, перемонтована, enter-анімація, aria, мок, запит API (say «без звернення до сервера»).
- **What on the picture proves the row** — the thing to look at, not the verdict word.
- A take two rows share is named under each of them, each time with the part of it that row is about.

Shots first, then the video. The reader lists a file once per criterion, under the criterion the spec map
gives the row — the file name says nothing about criteria. A row a later round carries
(`PASS (carried from round N …)`) keeps its last media; a row it re-checks — by hand or by its e2e test — shows only
what that round took, so a FAILED re-check never shows the PASS picture of before.

## Where they live

`work/<KEY>/screens/r<N>/` — beside the dispute screenshots of `rules/flow-phase-report.md` § 3 in `screens/`.
Local only: they never go to a PR, Jira or Slack unless the person attaches one. `history.sh archive` keeps
no images on purpose (history is in git; verify.md's rows keep the words), so they live until `/dev-close`
tears the work dir down.
