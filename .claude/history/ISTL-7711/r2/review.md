## round 1 · 2026-10-20T11:43:42+03:00 · tree f1ffbefa1877089e8c0d00e315de48ba91dfc6ee · panel

## Review (panel · 10 dimensions · bundle-based · + CodeRabbit)

CodeRabbit: `READY: coderabbit — 0 findings (0 critical, 0 major, 0 minor or less)`

### 🔴 Blocking (must fix — confirmed by an independent refuter)
- `src/app/core/components/main/main.component.ts:600` — Дифф прибирає закоментований registerCRMPopUp (єдиний згадуваний CallRIntegrationComponent), але delta не MODIFY-ить вимогу «Unreachable code is absent from the source tree». → Живий spec (dependency-hygiene/spec.md:23, сценарій «Comment-only mentions are gone») прямо стверджує: «CallRIntegrationComponent still has its single commented hit in main.component.ts (deferred to the firebase round)». Після цього раунду в src немає жодної згадки CallRIntegrationComponent (grep по worktree порожній), тож цей Then стає хибним. scenarios.md згадує зміну лише в «Also touches: deal-predictor-dialog», а не як MODIFIED до «Unreachable code is absent…» (вимога не входить ні в MODIFIED, ні в «Already true»). Це незадекларована зміна існуючої вимоги: після spec-sync живий spec суперечитиме коду. → **failing input:** grep -rn 'CallRIntegrationComponent' src/app --exclude='*.spec.ts' → 0 рядків, а living spec.md:23 вимагає рівно один закоментований хіт у main.component.ts → **fix:** Додати до scenarios.md у ## MODIFIED Requirements блок «### Requirement: Unreachable code is absent from the source tree» (повний текст вимоги з усіма п'ятьма сценаріями) із сценарієм «Comment-only mentions are gone», де Then: 0 хітів і для CallRIntegrationComponent (закоментований registerCRMPopUp прибрано в r2), плюс рядок «_Was: …single commented hit deferred to the firebase round_». Альтернатива: повернути закоментований блок, якщо рішення про його видалення не затверджене на gate. _[spec-delta]_

### 🟡 Non-blocking (optional — recorded, fixed only if the gate picks it; NOT adversarially refuted)
- `src/app/core/components/main/main.component.ts:600` — У MODIFIED «Neighbouring pages keep rendering» сценарій «Signup still reaches the phone step» дублює «Signup step-line and phone step» всередині тієї ж вимоги. → Обидва сценарії покривають signup step-line + phone step (UI-REGISTRATION-FLOW-01); перший — новий, другий — успадкований з living spec. Крім того, заміна вимоги повністю губить рядок «Also touches: coupon-club-landing «Legacy landing parity»» з living spec (рядок 75), хоча в delta його не перенесено. Merge-back замінить блок за іменем, тож це може непомітно прибрати cross-reference. → **fix:** Об'єднати два signup-сценарії в один (залишити існуючий із «Was»-приміткою про фінальне дерево) і перенести в «Also touches» рядок про coupon-club-landing. _[spec-delta]_
- `package-lock.json` — AC5: поріг підзадачі 58 (high < 11, critical < 3) після кроку 5 не досягнуто: в audit/after-step5.json high = 14 → У плані підзадача 58 прочитана як крок 5 (Decision 5), і рядок сценарію «Semver step lowers high and critical» (scenarios.md:136) перевіряє саме `audit/after-step5.json`: high < 11, critical < 3. У файлі зараз moderate 61 · high 14 · critical 1, тобто перевірка цього рядка на verify впаде. Поріг досягнуто лише після кроку 6 (prettier-eslint 17): high 8 · critical 1 в after-step6/after-step7. На фінальному дереві критерій тікета виконано за змістом, але читання «58 → крок 5» в доказах не збігається з фактом. Окремо: базлайн before.json має 22 high і 5 critical, а не 11 і 3, як у тікеті. → **failing input:** node -e 'console.log(require("/home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7711/audit/after-step5.json").metadata.vulnerabilities)' → high: 14 (рядок scenarios.md:136 очікує < 11) → **fix:** У FE-IMPACT § AC5 записати, що поріг 11/3 досягнуто після кроку 6 (8/1), а не після кроку 5 (14/1), і що базлайн на дереві був 22/5. Інший варіант: на Plan/Verify-гейті погодити, що «58» означає фінальне дерево, і переписати рядок scenarios.md:136. _[requirements]_
- `package.json` — AC10* / AC5: по-комітного доказу немає, бо весь раунд 2 не закомічений, а green-per-commit.md містить лише заглушку для кроку 4 → Рішення user 2026-10-20 (plan.md:4): один PR, окремий коміт на кожен крок (1, 2/2a, 3–7), і після кожного коміту рядок з rc для npm ci / build:prod / lint / suite у `audit/green-per-commit.md` (Foundation, сценарій «Each package commit stays green», scenarios.md:155). Насправді всі зміни package.json/lock раунду 2 лежать в одному незакоміченому дереві. green-per-commit.md має один рядок «крок 4 … див. after-step4.json» з прочерками замість rc, рядків для кроків 5–7 немає. Проміжні стани lock уже не відтворити, тож прив'язати регресію до кроку неможливо. ★ AC10 на фінальному дереві зелений (check.md round 3 PASS), тому це підкритерій, а не блокер. → **failing input:** cat /home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7711/audit/green-per-commit.md → одна рядок-заглушка без rc; рядок scenarios.md:155 очікує rc=0 для кожного з комітів 1, 2/2a, 3–7 → **fix:** Розбити зміни на коміти за кроками і на кожному прогнати npm ci → build:prod → lint → suite з записом rc. Якщо per-step lock уже не відтворити, записати у FE-IMPACT, що per-commit доказ замінено одним прогоном на фінальному дереві, і перевести рядок scenarios.md:155 у SKIPPED з причиною. _[requirements]_
- `package.json:62` — Крок 5 тікета: @intercom/messenger-js-sdk лишився на 0.0.14, хоча тікет називає 0.0.20, і причину ніде не записано → Тікет у кроці 5 перелічує «@intercom/messenger-js-sdk 0.0.20» серед оновлень, план (крок 4) теж включає його в список `npm update`. Але діапазон `^0.0.14` для версії 0.0.x означає рівно 0.0.14, тому `npm update` пакет не чіпає: у lock `node_modules/@intercom/messenger-js-sdk` = 0.0.14. Решта списку піднялась: dompurify 3.4.17, socket.io-client 4.8.4, uploadcare 1.35.1, growthbook 1.8.0, moment 2.31.0, jsdom 30.1.3, prettier 3.9.10. Пункт тікета мовчки не виконано, без рішення чи «deferred». → **failing input:** node -e 'console.log(require("/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7711/package-lock.json").packages["node_modules/@intercom/messenger-js-sdk"].version)' → 0.0.14 (тікет: 0.0.20) → **fix:** Або явно підняти діапазон (`npm i @intercom/messenger-js-sdk@^0.0.20`) і додати Intercom у smoke AC11, або записати у FE-IMPACT § AC5, що 0.0.x під caret не є semver-оновленням і пакет свідомо лишено. _[requirements]_

### Dimensions clean
- correctness, rxjs-signals, security, a11y, rules-conformance, ui-parity, spec-quality, spec-tamper, coderabbit


## round 2 · 2026-10-20T12:02:31+03:00 · tree f1ffbefa1877089e8c0d00e315de48ba91dfc6ee · reviewer

### Repro re-check
- `src/app/core/components/main/main.component.ts:600` — fixed (MODIFIED «Unreachable code is absent…» restates the living requirement verbatim except the one Then + _Was:_).

### 🔴 Blocking
- `.claude/work/ISTL-7711/perf/attribution.md:6-8` — messaging-chunk growth (+194.6 KB) not attributed; firebase Δ wrong (+14 643 B from the cited aggregates, not +12.5 KB; parts sum 69.7 not 67.7; KB/1000 vs compare.md KiB) — fix: recompute, keep both stats.json in perf/, attribute main.routes growth by package/(app) with numbers.
- `.claude/work/ISTL-7711/perf/attribution.md:10-21` — table omits the largest grower `(app)` +44 875 B; ~55 KB of +153 105 B unexplained; «не наш код» unproven — fix: add (app) row with reason, per-input diff, rename to «усі .js-чанки».

### Non-blocking
- attribution.md:9 — 3 nested idb@7.1.1 copies (~11.5 KB) removable only via overrides.
- attribution.md:3 — baselines c0afbdb91 vs 643332b76 (719 002 vs 720 906 B) not tied.
- scenarios.md:137 — Then wants both numbers in compare.md.
- scenarios.md:2 — «Already true» still lists now-MODIFIED requirements.
- scenarios.md:21 — title «Semver step…» no longer matches its Given (final tree).

## round 3 · 2026-10-20T13:26:33+03:00 · tree f1ffbefa1877089e8c0d00e315de48ba91dfc6ee · reviewer

### Repro re-check
- attribution.md:7 — fixed (firebase Δ +14 643 B, KiB). attribution.md:10 — fixed ((app) +44 875 B, rows sum to +153 105 B, residual 0).

### 🔴 Blocking
- `.claude/work/ISTL-7711/perf/attribution.md:22` — firebase-stack Δ misattributed: idb was already in the chunk (3 927 B); after = 4 copies (idb@8 + 3× idb@7.1.1 under @firebase/*) 15 911 B → firebase code ≈ +7 106 B, idb duplicates +11 984 B; dedupe/overrides of idb is the one lever not named — fix: split the row, drop «обгортка», name overrides:{idb} as an option.
- `.claude/work/ISTL-7711/perf/compare.md:24-30` — hand-written section in a generated file; `perf.sh compare` (the ★ check) overwrites it → AC9* evidence vanishes — fix: Then of AC9* reads attribution.md, or compare.mjs emits it.

### Non-blocking
- attribution.md:43 — bytesInOutput (+232.1 KiB) vs file (+190.0 KiB) units conflated in the gate conclusion.
- attribution.md:37-39 — «compiler output» right by exclusion (TS/esbuild unchanged) but two sentences false (sources did change, +273 B net; typical growth is +10 B median).
- attribution.md:5 — before build used ISTL-7709 node_modules (matches c0afbdb91 lock) — not stated.
- attribution.md:24 — 13 source chunks, not 6+; only tabs.mjs moved in.

## round 4 · 2026-10-20T13:43:23+03:00 · tree cfb570ec3d6c9439c2afaf0f372da0ff175bdcff · reviewer

### Repro re-check
- attribution.md:22 — fixed: one idb input (node_modules/idb/build/index.js, 4 618 B); 0 nested idb@7.1.1; `npm ls idb` deduped 8.0.0, exit 0.

### Blocking
- none. idb@8 API-compatible with @firebase/* (openDB/deleteDB only; 8.x breaking changes don't touch them); lock delta = only the 3 nested idb entries removed; out-of-scope pins unchanged; `npm ci --dry-run` rc=0 without --force; attribution tables recomputed exactly (residual 0 B).

### Non-blocking
- attribution.md:29 — four prose numbers from the pre-dedupe build (162 931 / 52 850 / +2 062 / +95 744) contradict the tables.
- attribution.md:52 — «залишок 0.8 KiB» is the attributed amplitude bucket; unexplained remainder is 0 B.
- compare.md:26-30 — chunk section still pre-dedupe (915 506 B, +93.5 KiB); FE-IMPACT must take numbers from attribution.md.
- verify.md:22-27 — push rows should say they ran after overrides idb@8.0.0.

## round 5 · 2026-10-20T14:28:08+03:00 · tree cfb570ec3d6c9439c2afaf0f372da0ff175bdcff · reviewer (no delta)

### Repro re-check
- Fix round 5 (Angular 22.2 migrations for core/cdk/material) changed no file: tree cfb570ec3 = round 4's, bundle FRESH, fix-scope READY (0 files). Round 4's review (0 blocking) stands; no reviewer spawned on an empty delta.

## round 6 · 2026-10-26T10:20:00+02:00 · tree d7f4c6e644117bc8fceff45d2afd0cf9ef3185ca · reviewer
Дельта: `git diff cfb570ec3` — раунд 6 fix-list (from merge): prettier 3.9 + no-useless-assignment у 23 файлах.
### Repro re-check
none
### Blocking
0
### Non-blocking
- 🟡 `src/app/modules/properties/components/filter-map/filter-map.component.ts:101` — `let exlCity;` без типу тепер неявний `any` (раніше виводився з `null`); поведінка та сама, `strict: false` компілює.
### Verified OK
- 12 прибраних ініціалізаторів: кожен шлях присвоює до читання (switch з default, if/else, if/else-if/else); ранніх return і замикань нема.
- 2 spec-файли — лише перенос рядків у `as`-cast, жоден assertion не змінено.
- решта — суто форматування.
