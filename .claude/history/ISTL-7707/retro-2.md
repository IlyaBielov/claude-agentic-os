---
key: ISTL-7707
retro: 2
returns: R1
round: r1
date: 2026-10-27
verdict: mixed
---
# ISTL-7707 · ретро 2 — на задеплоєному dev видалені картинки й ckeditor.js.map досі віддаються з 200, ~40 MB у бакеті не звільнено

## Що повернули
- R1 · jira · Karmanov Artem (QA) · 2026-10-27 — очікування з тікета (AC4): «after deploy to dev curl -I https://<dev-host>/assets/js/ckeditor5/ckeditor.js.map → 403/404», а також «−~40 MB» на деплої; фактично `curl -I` по старому шляху на dev (напр. `assets/sphere.gif`, `ckeditor.js.map`) дає 200 з реальним content-type і точним старим розміром (`sphere.gif` = 1 687 672 B). QA сам пише: «Код цель закрывает… принимать по коду — да», дефект — «D-DEPLOY-1 — деплой не удаляет старые ключи».

## Чиє це
Поведінка не з нашого диффу: `.github/actions/deploy-s3/action.yml` (шапка «Managed by terraform (ispeedtolead-terraform …). Edit there, not here.») робить `aws s3 sync` для `img/` і `assets/` без `--delete`; файл на `origin/main` з `fb73a94cb` (2026-10-01, до нашого cut 2026-10-08), PR #925 `.github/` не чіпає; його використовують dev/qa/stage/production CI. Вимога після шипу не змінилась (r1 `ticket.md` і тікет зараз мають той самий AC4; додались лише 2 коментарі QA і лейбл `Reopen`). Але наш процес мав цей пункт у руках і мовчки його загубив: AC4 у плані отримав одну долю «зроблено», його пост-деплойне речення не мало ні сценарію, ні `post-release`, ні рядка у FE-IMPACT. Тому `mixed`: першопричина — деплой (не наш), втеча — наша. FE-фіксу немає: на HEAD код правильний, лікується в terraform-шаблоні + разовим чищенням бакета (людина вже спитала Stanislav Chernov у DM, відповіді ще нема). Сам `curl` не відтворював: dev-хост віддає мені 301 (Cloudflare Access), спираюсь на перевірку QA по CI.

## Втеча 1 · research · пост-деплойне речення AC4 («after deploy to dev curl … → 403/404») і «менше сміття в S3» випали ще з дайджесту; ніхто не прочитав, як файли потрапляють у бакет
- де мали зловити: research → plan — розбір критеріїв: речення критерію, що перевіряється на задеплоєному середовищі, отримує власну долю, а для тікета, який видаляє файли зі `src/assets`, — прочитати `.github/actions/deploy-s3/action.yml` (лежить у тому ж FE-репо) і побачити `s3 sync` без `--delete`
- доказ: `r1/ticket.md` — «after deploy to dev curl -I https://<dev-host>/assets/js/ckeditor5/ckeditor.js.map → 403/404» і «less junk in S3 / CloudFront invalidation» · `r1/research.md` — «у dist лише ckeditor.js без .map» (дайджест AC4 без пост-деплойного речення) · `r1/research.md` — «❓ Метрики AC 3 (логи CloudFront через тиждень після релізу) … виходять за межі dev-циклу» (поза циклом позначено лише AC3) · `r1/plan.md` — «AC4 (dist ckeditor5 has only ckeditor.js + translations; editor opens; no .map 404) → commit 2.» · `r1/plan.md` — «AC4 «CKEditor без source map у збірці» → already true: round 1 proof, not re-certified.» · `r1/scenarios.md` — чотири рядки AC4, усі `check`/`verify·manual` на локальному дереві, жодного на dev-хості · `r1/ISTL-7707-FE-IMPACT.md` — «Not done here: a week of CloudFront 404 monitoring after release, and Lighthouse numbers on prod.» (про деплойне речення AC4 — нічого)
- чому пропустили: AC4 — складений критерій (білд · редактор · curl після деплою), а модель доль дає ОДНУ долю на критерій (`agents/planner.md` § Output — «one line per criterion … and its fate»); перші дві частини доводились локально, тож весь AC4 став «commit 2» / «already true», а третя розчинилась. Дайджест скоротив AC4 до «у dist» ще до плану, тож і план, і critic, і verify, і FE-IMPACT працювали вже з урізаною версією. Ніде в системі немає знання, що деплой не видаляє ключі: план навіть рахував економію «~2.5 MB per deploy» (`r1/plan.md:203`), не перевіривши, чи видалене з dist зникає з бакета.
- тип: gap
- урок: тікет, що видаляє чи перейменовує файл у `src/assets`, не прибирає його з задеплоєного бакета — критерій про 404 / звільнене місце на середовищі є `not FE` (DevOps) і питається на гейті плану
- scope: static-assets
- зміна: brief · `.claude/history/lessons.md` (через `history.sh lessons add --class research --scope static-assets`) — пастка capability `static-assets`, planner бачить її через `plan.md § Brief` лише для тікетів цього scope; до системних файлів не додає жодного байта. Текст brief (rule only): «Видалений чи перейменований файл зі `src/assets` лишається в бакеті: `deploy-s3` (terraform) синхронізує `assets/` і `img/` без `--delete`. Критерій про 404 чи звільнене місце на задеплоєному середовищі — `not FE` (DevOps): питання на гейті плану й рядок у FE-IMPACT; перевіряти за content-type, не кодом (SPA-fallback дає 200 text/html).» Ретайрити, щойно `--delete` з'явиться в шаблоні terraform.
- чому не скрипт: перевірку «diff видаляє файли під `src/assets` × `s3 sync` без `--delete` у `action.yml`» можна написати, але це факт інфраструктури, який DevOps от-от змінить (D-DEPLOY-1), — скрипт помер би разом із фіксом; brief із ретайром дешевший і не їде в кожен тікет
- спрацювало б: так — `round.md` має `capabilities: static-assets`, тож brief потрапив би в `### Уроки` плану; planner дав би деплойному реченню AC4 (і «−40 MB на деплої») долю `not FE` з причиною, на гейті плану це питання scope / «BE-зміна, на яку чекає FE» (`rules/phase-report.md` § 3) — людина спитала б DevOps 2026-10-12, а не після reopen, і FE-IMPACT сказав би QA заздалегідь, що на dev старі ключі лишаться
- існуючий урок: немає (у `lessons.md` жодного уроку про деплой / S3 / долю складеного критерію)

## Регресійний сценарій для фіксу
- Given dev задеплоєно після того, як DevOps додав `--delete` у `deploy-s3` (terraform) і вичистив orphan-ключі `dev-ispeedtolead-com` / When `curl -sI https://<dev-host>/assets/js/ckeditor5/ckeditor.js.map` і `…/assets/sphere.gif` / Then відповідь — не `application/json` / `image/gif` зі старим `content-length` (1 171 090 / 1 687 672), а SPA-fallback `text/html` або 403/404 — verify·e2e (пост-деплойна перевірка на dev-хості, FE-коду не стосується) · AC4

## Без уроку
- Генеричний скрипт у `scenarios-lint.sh` («речення критерію з `after deploy` / `on prod` / `curl https://` має окремий рядок `post-release`») не пропоную: він лише зберіг би речення в плані з долею «після релізу», але жоден крок після мержу не запускає `post-release`-критерії (`grep post-release` у `skills/` — порожньо), тож 200 на dev однаково знайшов би QA. Ця сама зміна R1 не ловить; щоб ловила, потрібна ще й пост-деплойна перевірка в `/dev-close` — дві зміни заради одного випадку.
- Друге прочитання звіту — «AC2/AC3 "немає 404 на assets" проходять тривіально» (SPA-fallback віддає 200 text/html на відсутній шлях): стосується post-release AC3 на CloudFront, не нашої локальної verify-перевірки; враховано в тексті brief («перевіряти за content-type»), окремого уроку не потребує.
