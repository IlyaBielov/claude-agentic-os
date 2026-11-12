## check-inbox · /auth/signup (крок після email) · guest · 2026-11-09T11:01:39Z
target: design/target-check-inbox-1280.png (pen x73yVh/IqnGp «01.1 Check your inbox») · 390: «mobile: у макеті нема»
also: design/target-email-1280.png (pen Q19gd — сам лист: кнопка Confirm email + код) · design/target-role-confirmed-1280.png (pen H2F11K — крок ролі + тост «Email confirmed — let's set up your feed.»)
before: design/shots/before/signup-start--default--1280.png (+390) — лише перший екран /auth/signup; сам SMS-крок «до» не знято: дійти до нього = створити реєстрацію на dev (запис у БД)
components: SignupComponent — src/app/pages/auth/signup/signup.component.ts · кроки signup-email/, signup-phone/ (+ signup-steps/signup-phone/), signup-role/ · reused: SmsCodeInputComponent (shared/components/sms-code-input, 6 клітинок) — кандидат для коду з email
інші місця SMS-коду: lead-checkout-account-step (гостьова покупка), phone-verify, set-password, coupon-club-quiz/quiz-phone — планувальнику визначити, які з них у тікеті (опис: main signup, get-leads-signup, auto-match-signup, гостьова покупка)
sizes (з макета): колонка 440 px по центру; іконка 56×56 рожевий фон; заголовок ~32 px bold, 2 рядки; статус-плашка «Waiting for you to click the link…» зі спінером, сірий фон; роздільник «or enter the 6-digit code from the email»; 6 клітинок 56×56, перша активна з червоною рамкою; «Resend link in 0:42» сірим до кінця відліку; «Wrong email? Change it» червоним; «Can't find it? Check Spam or Promotions.»; знизу липка кнопка «Open Gmail» з іконкою зовнішнього посилання
not in the mockup: мобільна ширина · стани помилок коду (неправильний / ліміт / протермінований) · opt-out помилка з лінком на support · сторінка /auth/confirm-email (loader → зелена галка, expired/replaced/used/invalid) · «Open Gmail» для не-Gmail адрес → питання для плану
conflicts: шапка макета (Back + 6-сегментний прогрес, червоне лого) ≠ поточна шапка /auth/signup (лише лого, прогресу на першому кроці нема) — перевірити на кроках після email, чи прогрес там уже є

## admin-sms-settings · /admin/settings → панель «SMS settings» · admin · 2026-11-09T11:01:39Z
target: макета нема (AC 18–20, тумблер email_validation_active)
before: не знято — панель згорнута (mat-expansion-panel, видима лише при sms_enabled), маніфест не клікає
components: SmsSettingsComponent — src/app/pages/admin/settings/sms-settings/sms-settings.component.{ts,html} · форма в settings.component.ts

## раунд 2 · повернення + перенесення перемикача · 2026-11-11T08:07:35Z

target: нових макетів нема — Pencil не підключений, оновлений roadmap-tasks.pen не відкрито; PNG макетів першого раунду в архів не потрапили (лишився опис розмірів у секції check-inbox вище)

before: не знято — у worktree вже код першого раунду, «до» зміненого коду не є «до»

screens: check-inbox (/auth/signup, крок після email — 6 дефектів Danylo 10.11) · /auth/confirm-email (мобільна вкладка не йде далі) · admin /admin/settings (перенесення перемикача)

components: перемикач зараз — src/app/pages/admin/settings/sms-settings/sms-settings.component.html:235-254 (mat-expansion-panel «Email validation», [data-testid=email-validation-toggle], formControlName email_validation_active) · поле ще в settings.store.ts і core/services/settings.service.ts

not in the mockup: панелі «Email settings» в адмінці нема — є «Mailing settings» (settings.component.html:185, app-mailing-settings) → питання для плану: «Email settings → Email validation» у словах Sergey = панель Mailing settings чи нова панель

conflicts: —
