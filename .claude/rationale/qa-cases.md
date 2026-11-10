# qa-cases — why it is the strong model, tries its cases and declares its writes

2026-11-10, `os-implement-2026-11-10.md` steps 11 and 15 (the ISTL-0796 sandbox run and three live tickets).

- The cases are what the implementer builds against (it reads them before any code) and what verify runs. A weak
  case costs twice: ISTL-0796 — 5 of 18 cases were on BE criteria the research had already put out of the FE's scope
  (BLOCKED at Review), 6 save cases could only be run on a mocked response, 2 direct-request cases were BLOCKED.
- It ran on sonnet / medium while the planner beside it took 10–20 min on the strongest model: the time was there.
  Now opus / high, and while the planner works it walks each P1 case on the serve up to the action (the route opens,
  the control exists under that name) and finds the account on dev — a step that cannot be done is rewritten now,
  not found at Review as BLOCKED.
- `Джерело:` — a failure is judged against the source, and a case with no source is an invented expectation.
- `Запис:` — the person's word 2026-11-10: saves go through the app for real so the BE is checked too
  (`rules/flow-dev-db.md` § Writes). The line is the declaration the plan gate shows and the ledger enforces.
- A revise changes only the cases a checker refuted, without the plan: the cases stay a second, independent reading.

Not done on purpose: a second blind run of all cases after the critic (it would see the same thing), a loop until
the critic is silent (one revise + one recheck; the rest is the person's question).

## 2026-11-10 — три правки з «Етапу V» (`os-implement-2026-11-10.md`, кроки 16, 21, 23)
- **`База: вже так`.** ISTL-0796 TC1 («у Source нема YouTube Ads») був правдою на dev ще до коду — список дає BE;
  кейс пройшов, а FE-зміну критерію на екрані не перевірив ніхто. Автор кейсів і так ходить по старому коду на
  репетиції, тож бачить це задарма: такий кейс лишається (показує, що нічого не зламали), але єдиним доказом
  критерію бути не може — `plan-cases-diff.sh` вимагає ще P1-кейс, що на базі не проходить, або `★ unit`. Репетиції
  не було → рядка нема і ніхто його не вимагає: вгадана «база» гірша за відсутню.
- **Регресійні кейси з повернень.** 4 тікети поспіль поверталися з однієї зони (`search-filters`), і перед
  наступним ніхто не дивився, що QA вже знаходив. Урок не дописується в інструкцію — він дістається пошуком
  (`claude-db.sh precedent --zone <KEY> --returns`), коли тікет чіпає ту саму зону: ≤ 3 кейси P2 з `Джерело:
  повернення ISTL-xxxx R<n>`. Це не «кейс на те, чого нема в джерелах»: джерело є, і його вже довела QA.
- **`C<n>`.** ISTL-7858 повернувся, бо коментар «Remove tooltip entirely» не став ні кроком, ні кейсом. Дайджест
  нумерує коментарі-вимоги, і скрипт рахує, що кожен — `Джерело` якогось кейса або рядок «Поза скоупом FE». Тікети,
  досліджені до 10.11, id не мають — там вимагається лише покриття критеріїв.
