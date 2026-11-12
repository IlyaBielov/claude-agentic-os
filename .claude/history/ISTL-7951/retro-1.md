---
key: ISTL-7951
retro: 1
returns: R1
round: r1
date: 2026-11-11
verdict: mixed
---
# ISTL-7951 · ретро 1 — після мержу #999: порожній тост, старий код не працює, cooldown одразу, повторний signup без підтвердження, телефон зникає, мобільна вкладка не йде далі

## Що повернули
- R1 · jira (коментар 37926) · Danylo Lozenko · 2026-11-10 — шість FE-пунктів:
  1. тост «Email confirmed — let's set up your feed.» — біла плашка без видимого тексту, згори справа, з червоною смугою (очікувалось: темна пігулка з текстом, як у макеті H2F11K);
  2. закрив вкладку на «Check your inbox», відкрив /auth/signup у новій з тим самим email → крок сам шле новий лист, код зі старого листа — «Invalid code» (очікувалось: fallback тікета — код із того самого листа працює);
  3. «Check your inbox» відкрито вдруге до 60 с → одразу червоне «Please wait a moment before requesting another email.», «Resend link» активний без відліку (очікувалось: відлік, Resend недоступний);
  4. знову /auth/signup у тій самій вкладці після підтвердження, той самий email → одразу крок телефону (очікувалось: verification_id скинуто, знову «Check your inbox»);
  5. гостьова покупка: після «User with this phone number already exists.» поле телефону порожнє (очікувалось: номер лишається);
  6. на телефоні вкладка signup у фоні пропускає подію сокета й після повернення не йде далі сама (код працює).

## Чиє це
Змішано. Пункти 1–5 — наш код: на HEAD гілки `7a5540449` (= мерж `c86c86887e57`) усе на місці; коміти в `origin/dev` після мержу цих файлів не торкались (лише ISTL-7911 у `lead-checkout.store.ts`, інше місце). Пункт 6 — не наш: тікет для вкладки, що пропустила подію («closed, asleep, or the socket was down»), дає fallback кодом, і він працює; самостійний перехід потребує BE-ендпоінта статусу, якого нема (Stanislav 10.11: «needs a status endpoint … once the business answers»). BE-пункти Danylo (email з gtoken, email_verified, текст листа) — BE, полагоджено на dev 10.11; Google без email_verified тепер потребує кроку «Check your inbox» — вимога уточнена після мержу (AC15 тоді: «Google signups work as before, without a code»), це не втеча, а скоуп фікс-раунду.

## Втеча 1 · implement · тост білий на білому, а verify зарахував його за текстом у DOM
- де мали зловити: verify, TC5 (`Екран: тост «Email confirmed — let's set up your feed.»`) — на скріншоті proving state, який verify і так робить
- доказ: `r1/verify.md` — «TC5 — PASS (mocked verify-code): 123456 → verify-code { email, code } → 200 → тост «Email confirmed — let's set up your feed.», крок «Add phone number» (Step 3 of 7)»; диф `src/styles.scss` — `.signup-toast .mat-mdc-snack-bar-label { padding: 0; color: #fff; }`, а фон панелі перекриває глобальна тема `src/theme/stl-material-snackbar.scss:54` (`.mdc-snackbar__surface`); `r1/review.md` — «тост іде через MatSnackBar (LiveAnnouncer)» у Verified OK
- чому пропустили: `agents/verify.md:31` судить `Екран` за snapshot — це дерево доступності: текст там є незалежно від кольору. Скріншот (крок 5) робиться, але доказом не є. Рев'ю бачило лише SCSS-код.
- тип: gap
- урок: `Екран` кейсу оцінюється на скріншоті proving state: названий текст читається, введені значення на місці
- зміна: replace · `.claude/agents/verify.md` § Per case — кроки 2 і 5 злито в один; історія ISTL-0796 з § Write the round — у rationale · −10 B
  ```
  - 2. **Екран** — the snapshot shows what `Екран:` says.
  - 5. One screenshot at the proving state: `screens/r<N>/tc<n>.png` under `work/<KEY>/` (mkdir once).
  + 2. **Екран** — on the screenshot of the proving state (`screens/r<N>/tc<n>.png` under `work/<KEY>/`, mkdir once):
  +    each text it names readable, each value the steps typed still in its field (L-131).
  (кроки 3, 4, 6 → 3, 4, 5)
  - is `### Вердикт: не запускалось (середовище: <що>)`, never `PASS`: nothing was checked (ISTL-0796 round 2 read
  - «PASS» over 0 of 15 cases). PARTIAL only when …
  + is `### Вердикт: не запускалось (середовище: <що>)`, never `PASS`: nothing was checked. PARTIAL only when …
  ```
  історія → `.claude/rationale/verify.md` § L-131 (ISTL-7951: білий тост, порожнє поле телефону) і туди ж рядок ISTL-0796
- спрацювало б: так — на скріншоті TC5 видно білу плашку без тексту згори справа; «текст читається» дає FAILED (код) з доказом
- існуючий урок: немає

## Втеча 2 · implement · крок сам шле новий лист у новій вкладці — код зі старого листа анульовано
- де мали зловити: review — рецензент назвав дефект із відтворенням і рядком тікета, але залишив нотаткою; auto PASS — до людини нотатка не дійшла
- доказ: `r1/review.md` (round 7, Notes (not blocking)) — «`auth-store.service.ts:552-566` — стан листа зберігається в sessionStorage. Якщо вкладку закрили, а потім заново ввели той самий email, піде новий лист, і BE анулює код зі старого (а після кулдауну, 60 с, і посилання). Тікет у fallback згадує й закриту вкладку. Новий лист приходить, тож глухого кута нема.»; `r1/ticket.md` — «Fallback: if the tab missed the event (it was closed, asleep, or the socket was down), typing the code from the same email still works»; `r1/verify.md` (round 7) — «TC7 — PASS (mocked): після «кліку» код 444444 → verify-code 200» — у тій самій вкладці, хоча `Хто:` кейсу — «вкладка закрита/без сокета (відкрити заново з тим самим stl-registration-id)»
- чому пропустили: поріг «Blocking» рецензент прочитав як «глухий кут», а не як «не те, що каже тікет»: обхід (прийде новий лист) перевів дефект у нотатку. Правило вже вимагало блокувати неправильний результат із відтворенням — не спрацювало.
- тип: adherence — `.claude/agents/reviewer.md:36-38` («Blocking = a user (or the BE) gets a wrong result, and you can say how»)
- урок: розбіжність із тікетом, яку можна показати кроками, блокує, навіть коли повтор чи очікування її обходить
- зміна: replace · `.claude/agents/reviewer.md` § Severity — what blocks — визначення переписано коротше й прив'язано до тікета · −75 B
  ```
  - **Blocking** = a user (or the BE) gets a wrong result, and you can say how: the steps or the input, and what
  - happens. No repro you can state → it is not blocking; write it as a note. A test you would have written
  - differently, a name, a refactor, a pre-existing bug the diff does not touch — notes, never blocking.
  + **Blocking** = what a user (or the BE) gets differs from the ticket, and you can show it with steps — even when a
  + retry or a wait gets around it (L-130). No repro → a note; so are a test, a name, a refactor, a bug the diff does not touch.
  ```
  історія → `.claude/rationale/reviewer.md` § L-130
- спрацювало б: так — у нотатці є і кроки, і рядок тікета; «глухого кута нема» за новим рядком не причина — блокер → фікс-раунд (лічильник раундів скинув re-plan r4, ліміт не заважав)
- існуючий урок: немає для рецензента; L-124 (verify: PASS лише коли пройдено все, що кейс називає) називає сторінку, роль і дію, а не стартовий стан `Хто:` — TC7 у відкритій вкладці під нього формально проходить

## Втеча 3 · implement · повторне відкриття «Check your inbox» до 60 с — червона помилка cooldown і Resend без відліку
- де мали зловити: review — той самий механізм, що у Втечі 2: нотатка тягнулась з раунду 3 до раунду 7
- доказ: `r1/review.md` (round 3) — «`email-confirm-flow.component.ts` `onSendError(ResendCooldown)`: якщо перший лист отримав 429, `canResendAt` лишається `null`, і «Resend link» видно одразу … Обидва пункти перенесено з попередніх раундів.»; там само (лінза UI) — «Глухого кута немає: після 60 с усе працює.» і «Якщо BE віддає в тілі 429 `can_resend_at`, варто взяти його. Якщо ні, поставити `Date.now() + 60s`.»; round 7 — «відлік не ставиться, і «Resend link» видно, хоча BE його відхилить (уже відмічено в попередньому рев'ю)»; `r1/ticket.md` AC10 — «Resend is unavailable until the countdown ends.»
- чому пропустили: як у Втечі 2 — обхід («після 60 с усе працює») зробив розбіжність з AC10 нотаткою; 429 тоді не мав `can_resend_at` (Stanislav додав 10.11), але FE-фолбек рецензент сам назвав
- тип: adherence — `.claude/agents/reviewer.md:36-38`
- урок: той самий, L-130
- зміна: та сама, що у Втечі 2 (одна правка `reviewer.md`)
- спрацювало б: так — AC10 + відтворення («Change it» → той самий email → Continue до 60 с) уже записані рецензентом
- існуючий урок: немає

## Втеча 4 · plan · «почав signup знову в тій самій вкладці» — гілка правила без кейсу
- де мали зловити: qa-cases — правило з розділу «Email changed after confirmation» має дві гілки, кейс отримала одна
- доказ: `r1/ticket.md` — «The user goes back and changes the email, or starts signup again in the same tab (same stl-registration-id): the FE drops verification_id, and the email step leads to "Check your inbox" again.»; `r1/qa-cases.md` — «TC14 · P1 · AC11 — «Change it» і зміна email», «TC15 · P2 · AC11 — Назад/вперед без зміни email: нового листа немає» — кейсу «знову /auth/signup» нема; `r1/review.md` (round 5, Verified OK) — «Повторний Continue з тим самим email знову пропускає inbox.»
- чому пропустили: `agents/qa-cases.md` § Read 2 робить критеріями списки приймання й коментарі; правило в описі, де «або» з'єднує дві дії, дало кейс тільки для першої. Без кейсу код відновлює підтвердження з sessionStorage при будь-якому вході на /auth/signup, і ні план-гейт, ні verify не мали чим це помітити. Оригінальний план r1 в архіві не збережено (лише дельта r4), тож що було в його `## Розуміння`, не видно.
- тип: gap
- урок: кожне правило опису тікета — критерій, і кожна гілка «або» в ньому отримує свій кейс
- зміна: replace · `.claude/agents/qa-cases.md` § Read 2 — рядок L-122 розширено на правила опису; історія ISTL-7858 з того ж абзацу — у rationale · −3 B
  ```
  - 2. `work/<KEY>/ticket.md` — the description, every acceptance list (UX acceptance, Additional — each item an AC,
  -    in QA's numbering) and EVERY comment: …
  + 2. `work/<KEY>/ticket.md` — the description (each rule, each branch of an «or» its own case — L-132), every
  +    acceptance list (UX acceptance, Additional — each item an AC, in QA's numbering) and EVERY comment: …
  -    reason — `plan-cases-diff.sh` counts them (a comment nobody turned into a case is how ISTL-7858 came back).
  +    reason (`plan-cases-diff.sh` counts them).
  ```
  історія → `.claude/rationale/qa-cases.md` § L-132 (+ рядок ISTL-7858)
- спрацювало б: так, з середньою певністю — кейс «знову /auth/signup, той самий email → Check your inbox, новий send-code» стоїть на план-гейті й у verify; на коді r1 він FAILED (код). Якщо продукт вважає поточну поведінку правильною (Danylo це допускає), кейс виніс би це питання на план-гейт до коду
- існуючий урок: L-122 (кожен пункт списку приймання — AC) — не спрацював, бо рядок у розділі опису, не в списку; правка міняє його рядок, не дублює

## Втеча 5 · implement · поле телефону порожнє після помилки «зайнятий номер» у гостьовій покупці
- де мали зловити: verify, TC27 — скріншот proving state показує поле під помилкою
- доказ: диф `lead-checkout-account-step.component.html` — форму загорнуто в `@if (stage() === 'email') { … } @else { <form …> }` (на `origin/main` форма без обгортки), тож повернення з «Check your inbox» створює поля заново; коментар самого компонента в `ngAfterViewInit` — «<app-input> uses model-based CVA with Default CD, so writeValue from our OnPush parent needs an explicit CD trigger to reach the DOM» — а патч значень виконується лише раз; `checkPhone` бере номер із контрола → 403 під полем, яке виглядає порожнім. `r1/verify.md` (round 8) — «TC27 — PASS (mocked 403): … під полем телефону «User with this phone number already exists.»; first-time-lead і sms_verifications не йшли» — значення поля не дивились; `r1/qa-cases.md` TC27 `Екран` називає лише текст помилки
- чому пропустили: план r4 описав стан помилки текстом («`403` … під полем телефону»), а не тим, що лишається у формі; verify дивився snapshot на текст. Механізм виведено з коду, у браузері не відтворено.
- тип: bug
- урок: той самий, що у Втечі 1 (L-131: «each value the steps typed still in its field»)
- зміна: та сама правка `verify.md`
- спрацювало б: так — на скріншоті TC27 номер, введений у `Кроки`, відсутній у полі
- існуючий урок: немає

## Втеча 6 · not-ours · мобільна вкладка у фоні пропускає подію сокета
- де мали зловити: —
- доказ: `r1/ticket.md` — «Fallback: if the tab missed the event (it was closed, asleep, or the socket was down), typing the code from the same email still works»; Danylo 10.11 — «Код працює. Питання до бізнесу вже поставили»; Stanislav 10.11 — «FE item 6 … needs a status endpoint on the backend (e.g. by registration_id). We'll add it once the business answers the open question.»
- чому пропустили: не пропустили — поведінка відповідає тікету; автоперехід після пропущеної події — нова вимога, що чекає на BE
- тип: —
- урок: немає — не наш процес
- спрацювало б: ні → урок не пропоную
- існуючий урок: немає

## Регресійний QA-кейс для фіксу
- Хто: гість, новий email (`ilya-…+7951-<n>@`), email_validation_active = true
- Кроки: 1. /auth/signup → email A → «Check your inbox» (лист 1, код K1) 2. закрити вкладку 3. до 60 с: нова вкладка /auth/signup → email A → Continue 4. ввести K1 5. повторити кроки 1–3 після 60 с і ввести код з першого листа 6. після підтвердження — знову /auth/signup у тій самій вкладці, email A
- Екран: крок 3 — «Check your inbox» без червоної помилки cooldown, «Resend link in 0:xx» з відліком, кнопки Resend нема до кінця відліку; крок 4/5 — темний тост із читабельним «Email confirmed — let's set up your feed.» знизу, без червоної смуги, крок телефону; крок 6 — знову «Check your inbox» (або питання до Sergey, якщо продукт скаже інакше)
- Запит: кроки 3 і 5 — нового `POST /api/v2/user/signup/email/send-code` нема (або 429 `VERIFICATION_RESEND_COOLDOWN` з `can_resend_at`, і відлік береться з нього); крок 4 — `POST …/verify-code { email: A, code: K1 }` → 200 `{ verification_id }`; крок 6 — новий `send-code { email: A, registration_id }`
- БД: `signup_email_verifications` — для email A після кроків 3–5 один рядок (перший не `invalidated`), `verified_via: 'code'`
- Також у фікс-раунді: гостьова покупка, `phone_validation_active = false`, зайнятий номер → 403 → номер лишається в полі (`Екран` на скріншоті)
