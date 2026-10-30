---
key: ISTL-7895
round: r1
title: Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer
origin: 2026-10-27T08:46:02+02:00
archived: 2026-10-30T15:42:46+02:00
branch: feature/ISTL-7895-warm-transfer-v1-ai-calls
pr: 973
ships: 1
merged: 2026-10-30T13:06:33Z
dev_sha: f465cdfc917b
capabilities: automatch-warm-transfer, mycrm-warm-transfer-result, orders-list-filters
implement_rounds: 14
verify_runs: 13
verify_fails: 9
review_rounds: 13
gate_notes: 63
files: 18
---

# ISTL-7895 · r1 — Warm transfer v1: AI calls the seller after an AutoMatch sale and connects the buyer

Знімок `work/ISTL-7895/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- research gate: 7902 — після релізу v1; гілка епіка = 7896 + 7900
- research gate: Контракт BE — мокаємо за власною схемою, після готовності BE переробимо
- plan gate: Other — мок-контракт передбачити з коду BE (як зробить Oleksii); нічого BE не надсилати; спершу UI на моках, підключення до API і переробка запитів — потім
- plan gate: Під розглядом — needs_review у покупця = «Calling now», fee не показуємо
- plan gate: AutoConnect — банер AutoConnect не чіпаємо
- review gate: Other — read-only блок WT покупця стоїть у subscription2-view (старий дизайн, юзер його не має бачити); перенести в новий дизайн AutoMatch
- review gate: Other — адмін-форма програми: блок умов WT (опис AI caller, total, години, billing, повернення fee, оплата, бюджети, receiving phone, How pricing works) сховати за тултіпом біля «Enable warm transfers»
- review gate: Тултіп — Коротко + тултіп (ціна і дві billing-умови видимі, решта за ⓘ, відкривається кліком і з клавіатури)
- review gate: Помилки — Показувати помилку (floor-guard: пошук провайдерів і аналіз дзвінка)
- review gate: Виправити
- ship gate: Main — без комітів: оновити гілку до origin/main, накласти наші незакомічені зміни зверху (BE не готовий, усе на моках, переробимо пізніше); нічого не комітити й не пушити
- research gate: Бекенд — Ігнорувати сигнал (розбіжності з BE — коли виїде на dev); нотатка: «артефакт публічний, передивись» — повторне читання дало лише оболонку Claude Docs, вміст доступний тільки через конектор Claude Docs, якого в сесії нема
- research gate: Other — людина вставила текст BE FE Spec (Oleksii, 28.10) → work/ISTL-7895/be-fe-spec-2026-10-28.md; розбіжності: провайдери (settings provider_ids vs тогл Сергія), resolve + earnings поза планом, решта — адаптація моків
- research gate: Провайдери — Спитати обох: через Oleksii Tupota, він питає Сергія (settings provider_ids vs provider.warm_transfer_friendly)
- research gate: Обсяг — теж питання до Олексія: Resolve needs_review + warm-transfer-earnings у v1? черга — вкладка чи пресет фільтра?
- plan gate: Needs review — Як у BE: fee (held) (покупець при needs_review бачить fee «(held)», рішення 27.10 замінено)
- plan gate: Копі — Спитати Сергія (тултіп fee, hint телефону, адмін-статуси); до відповіді — копі тікета, без тултіпа
- plan gate: Години — Спитати Сергія; до відповіді рядок «Calling hours» схований, AC15 later
- plan gate: Контракт BE — Other: «Покажи яких полів немає, я спитаю в Сергія чи будемо доробляти»
- plan gate: Поки що зупинитися — чекаємо Oleksii Tupota (Q1 провайдери, Q2 Resolve/earnings) і Sergey Maystrenko (Q3 години, Q4 поля BE, Q6 копі); план за гейтом, повернення — /dev-plan ISTL-7895
- plan gate: Other — відповіді Сергія: Q1 тогл провайдера (A), Олексій доробляє BE · Q4 поля (хто взяв, адреса, callback/інші покупці, Events) — Олексій доробить що зможе, FE показує що прийде · Q3 години — з AutoConnect юзера, один номер · Q6 hint телефону — як у тікеті (A) · ціна: 0 вимикає WT, порожнє — помилка, hint про 0 · Q2 Resolve — робимо, черга — пункт «Needs review» у фільтрі (Б), earnings — показуємо · решта чекає BE, інше реалізовуємо
- plan gate: Олексій — «Він вже все зробив, відправляти не треба» (BE 70aedc490: warm_transfer_enabled, 0 = off); стара Slack-чернетка не відправлена
- implement gate: Гілка — Підтягнути: WIP перенесено на origin/main 443fe6dcd без конфліктів (бекап work/ISTL-7895/wip-2026-10-29T1156.patch; stash istl-7895-pull-2026-10-29T1156 лишився — drop за людиною)
- implement gate: Реалізація — Спек застарів — оновити
- implement gate: Реалізація — Повторити
- implement gate: Реалізація — Спек застарів — оновити (AC18 result spec helper)
- implement gate: Реалізація — Повторити
- review gate: Годинник — Залишити (auto-match-list.component.ts:84 catchError → загальне речення — так задумано)
- review gate: Виправити
- review gate: Запис — Додати в умови WT (Vladyslav Khoroshykh: попередження про запис warm-transfer дзвінка) — рядок «Warm-transfer calls are recorded.» у панелі умов ⓘ (картка покупця + адмін-діалог); амендмент після поточного fix-раунду
- review gate: Magic question — Sergey Maystrenko (Slack 14:51): «Про magic question, так, тільки адміну» — рядки «Other buyers called in the last 30 days» і «What the seller said about other buyers» лише адміну; покупець бачить 8 рядків; амендмент після поточного fix-раунду
- implement gate: Реалізація — Спек застарів — оновити (utils.spec.ts:480 events)
- implement gate: Реалізація — Повторити
- implement gate: Реалізація — Спек застарів — оновити (sweep for both amendments)
- implement gate: Реалізація — Повторити
- review gate: Resolve — Показати → fix item (warm-transfer-admin-details.component.ts:123)
- review gate: Виправити
- implement gate: Реалізація — Зупинити ISTL-7918 (звільнити пам'ять для suite)
- review gate: Виправити
- implement gate: Тести — Локально (revert src/test-setup.ts, cleanup лише в спеках тікета, що течуть)
- review gate: Виправити
- review gate: Виправити
- ship gate: Лінт і тести — Комітити без цього (sidebar-menu spec red on origin/main ec15eeab4, not ours)
- ship gate: Тільки коміт, без push — FE 816372dd7 (80 files), e2e 35b1688 (18 files, not pushed); nothing left the machine
- research gate: Гілка — Rebase на origin/main (2 коміти PR #970 fix-tests, лагодить sidebar-menu spec)
- research gate: Дослідження — Підписи і спек: seller_contact enum за Владиславом (live_seller, other_person, voicemail, unknown) — voicemail → «Voicemail», unknown → «Unknown», no_answer прибрати, спек; амендмент до плану
- ship gate: Докази — Комітити з причиною: ★ AC2/7/15/20/21/22 carried (дельта їх не зачіпала); їхні e2e-тести пройшли на тому ж дереві 161caf27 (e2e-runs.tsv 2026-10-30 10:32, 16/16)
- ship gate: e2e — Не пушити (поїде через PR тестів на /dev-merge)
- ship gate: Other — спершу показати, як протестувати самому, з лінками; push ще не підтверджено
- ship gate: Other — прибрати всі моки з коду (?wt_mocks, фікстурний оверлей); push не підтверджено
- ship gate: Спершу виправити — зняти мок-шар (fix-list round 11, 6 пунктів; plan.md Amendments 2026-10-30)
- ship gate: Далі — Поки що зупинитися · NEXT: /dev-implement ISTL-7895 (fix-list round 11 — зняти мок-шар), потім review → /dev-push ISTL-7895 --push
- implement gate: Гілка — Rebase і далі
- implement gate: Реалізація — Спек застарів — оновити (filters-more.component.spec.ts:1904)
- implement gate: Повторити → /dev-implement (check only: ACs PASS on tree, critics OK)
- implement gate: Other — Ігноруй це. Треба іти далі (e2e FILTER-01 «Needs review» step red on real dev data + e2e map-freshness lint — left; 22-chip edit kept)
- ship gate: e2e — Не пушити (поїде PR тестів на /dev-merge)
- ship gate: Далі → /dev-merge
- merge gate: conflicts — Розв'язати разом: --take-dev 13 files untouched by the branch (incl. lucide-icons.svg deleted on dev); union both sides in subscription.model.ts, order-edit.component.ts, filters-more.component.spec.ts
- merge gate: fixes folded — ask again (spec brace closer in filters-more union, growthbook.service.ts + 2 lead-item-provider specs kept as on dev — main's lead-redesign / Guaranteed Fresh changes met dev's taken files, prettier on 2 WT files)
- merge gate: Далі — Закрити → /dev-close
- retro gate: retro-1 · ours · уроки L-112 L-113 L-114 L-115 L-116
- close gate: Закрити · PR тестів — Поки що не відкривати
