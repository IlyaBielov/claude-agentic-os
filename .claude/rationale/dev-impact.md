# dev-impact — rationale

## L-121 — the FE-Impact gate shows which answers of people went into the doc (ISTL-7923 retro-1)
At the upload gate the selector said «англійською, для QA, BE і PM». The person asked «Це тікет треба передать на
бекен? І навіщо щось писати для PM?», then «ТИ в імпакту описав зміни про які ми спілкувались в чатах?». The doc had
them (Nane → What changed / Why, Павло and Yevhen → Context), but the selector did not show it. `dev-impact.sh` gave
the selector only the CI line; the people's answers in `state.md` (`settled — <who>`, `gate:`) and the open `wait:`
lines never reached the gate, and the header named a reader the doc does not have. ~2 min. The script now prints a
`decisions:` block — every `settled —` line, every `gate:` answer of the phases that shape the doc, every `wait:` no
later settled / gate line names its person in — and `--decisions` prints only that block (the doc untouched).
`impact.md` § 3 puts it in the question; the template header names QA · BE. Retro: history/ISTL-7923/retro-1.md.
