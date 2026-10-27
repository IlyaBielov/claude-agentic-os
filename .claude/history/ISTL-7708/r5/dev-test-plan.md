# ISTL-7708 · План ручної перевірки

Тікет: Єдина система іконок: один спрайт, заміна mat-icon / FontAwesome / app-svg-icons, lint-правило
Сервер: http://localhost:4203 · джерело: verify.md, раунд 3 (2026-10-26 15:53) · вердикт: PASS

## Сторінки для перевірки

### 1. 🟢 Font Awesome classes are replaced in user-facing templates · Admin routes render no Font Awesome glyph and every icon from the sprite
- Роль: admin
- Сторінки: http://localhost:4203/media/icons · http://localhost:4203/users · http://localhost:4203/coupons · http://localhost:4203/optout-phones · http://localhost:4203/game-mode-subscription-list
- Що перевірено: admin (saved state), 53 admin-маршрутів з main.routes.ts пройдено `goto`: 51 дали page.url() = запитаний, 0 `i.fa*`, 0 нерозв'язаних символів, 0 порожніх `app-icon`, appIcons > 0; 0 запитів fontawesome/webfonts/all.css/assets/icons; один спрайт `/media/icons.svg` за всю сесію. users-edit (Details на /users): 23 app-icon, 0 fa; coupon-edit (Details на /coupons): app-coupon-edit у діалозі, 0 fa, 0 …

### 2. 🟢 Font Awesome assets are gone · No Font Awesome request on any page
- Роль: wholesaler
- Сторінки: http://localhost:4203/leads · http://localhost:4203/my-leads · http://localhost:4203/assets/icons
- Що перевірено: wholesaler, /leads → reload → /my-leads; на кожній сторінці Resource Timing без запитів до fontawesome/webfonts/all.min.css і без /assets/icons/ (0 legacy), `i.fa*` = 0, `app-icon` = 101 / 102 / 132

### 3. 🟢 One sprite file within the size budget · Optimized drawings look as before
- Роль: не названа у verify
- Сторінки: http://localhost:4203/game-mode · http://localhost:4203/issue-create · http://localhost:4203/comping
- Що перевірено (перевірено в раунді 1): 10 представників (subscriptions, bookmark-filled, info-filled, wallet-header-icons, chevron-down-header-icons, clock-icons, cart, check, automated-leads, provider) відрендерені 48 px з обох спрайтів (289 149 Б dev → 231 506 Б гілка), побітовий diff: 8 ідентичні; cart (27 px, макс. 63/255) і automated-leads (3 px, макс. 49) відрізняються лише антиаліасингом по краях, bbox і форма однакові (±1 px).…

### 4. 🟢 Icon host lays out inline-flex · Admin layout families keep the glyph box and the line
- Роль: admin
- Сторінки: http://localhost:4203/leads · http://localhost:4203/users · http://localhost:4203/lead-hub · http://localhost:4203/providers · http://localhost:4203/provider/<id> · http://localhost:4203/settings · http://localhost:4203/dashboard · http://localhost:4203/conflict/<id> · http://localhost:4203/affiliations · http://localhost:4203/referrals · http://localhost:4203/upsale-orders · http://localhost:4203/prices · http://localhost:4203/prices-category · http://localhost:4203/newsletters/create · http://localhost:4203/notifications/create · http://localhost:4203/cities · http://localhost:4203/autobuy-coupon-club-list · http://localhost:4203/coupons · http://localhost:4203/conflict
- Що перевірено (перевірено в раунді 1): ilya-admin@ на 18 маршрутах (/leads, /users, /lead-hub, /providers, /provider/<id>, /settings, /dashboard, /conflict/<id>, /affiliations, /referrals, /upsale-orders, /prices, /prices-category, /newsletters/create, /notifications/create, /cities, /autobuy-coupon-club-list, /coupons): жодної іконки в рядку з текстом не зміщено по вертикалі (>8px) і жодної розміром <4px; карети /conflict sort: текст…

### 5. 🟢 Icon host lays out inline-flex · User-facing families keep their place after the host change
- Роль: wholesaler, admin
- Сторінки: http://localhost:4203/leads · http://localhost:4203/auto-match · http://localhost:4203/profile/integrations · http://localhost:4203/company · http://localhost:4203/profile/account · http://localhost:4203/issue-create · http://localhost:4203/leads/create
- Що перевірено (перевірено в раунді 2): wholesaler/admin на :4203, для кожного `app-icon` перевірено, що він не переноситься на новий рядок відносно сусіда: /leads (88 іконок), /auto-match (40/114), /profile/integrations (27), /company (19), /profile/account (24), /issue-create (27), /leads/create як admin (27) — 0 переносів. На /leads «?» (1261,312) і Search на одному рядку, search-іконка лише ліва в інпуті 24x24, прихованої немає.

### 6. 🟤 One sprite file within the size budget · Sprite size is inside the budget
- Роль: не названа у verify
- Сторінки: http://localhost:4203/dev-push
- Що перевірено (перевірено в раунді 2): `ls src/assets/icons` = один файл icons.svg; `stat` = 231 506 Б, що більше за 184 320 (+47 186 Б над верхньою межею); відхилення йде у FE-Impact. Merged tree — на кроці /dev-push.

### 7. 🟤 One sprite file within the size budget · Sprite size is recorded for the branch and the merged tree
- Роль: не названа у verify
- Сторінки: http://localhost:4203/dev-push
- Що перевірено (перевірено в раунді 1): гілка виміряна — `stat -c %s icons.svg` = 231506 Б, 427 символів (було 271 638 після кроку 4; svgo −40 132 Б), `check-icons --sizes` дає топ-30 (найважчі properties/lead-zestimate по 1655 Б), exit 0, (a)–(f) = 0. Відхилення від норми AC2 (184 320 Б): +47 186 Б, ще не названо у FE-Impact (файлу ще нема, `work/ISTL-7708/ISTL-7708-FE-IMPACT.md`); число merged tree зараз не порахувати (origin/dev спр…

### 8. 🟤 Font Awesome classes are replaced in user-facing templates · The merged tree has no unmoved ISTL-7705 file
- Роль: не названа у verify
- Сторінки: http://localhost:4203/dev-push
- Що перевірено (перевірено в раунді 1): SKIPPED (/dev-push: dry-run мержа ще не було)

### 9. 🟤 Font Awesome assets are gone · The merged tree carries no Font Awesome class
- Роль: не названа у verify
- Сторінки: http://localhost:4203/dev-push
- Що перевірено (перевірено в раунді 2): потрібен dry-run мержа; на гілці grep = 0, check-icons OK.

### 10. 🟤 Font Awesome classes are replaced in user-facing templates · Old lead card renders its six icons from the sprite
- Роль: admin
- Сторінки: http://localhost:4203/leads · http://localhost:4203/assets/fontawesome · http://localhost:4203/assets/icons
- Що перевірено (перевірено в раунді 1): ilya-admin@, мок GrowthBook (`/api/features/sdk-4y7ZPZGJ6x853PWa` → `lead-redesign: false`, після очищення `gbFeaturesCache`) — на /leads стара картка `app-lead-card`, 0 `i.fa*`, 0 запитів `/assets/fontawesome/`|`/assets/icons/`; розгорнута картка: `lead-*` іконки деталей 25×25 колір rgb(110,113,145), host inline-flex. Решта іконок: `pencil` 12×12 червоний; `info` 14×14 (реальний TVC-лід через фі…

### 11. 🟤 Legacy svg-icons component is removed · The merged tree is green
- Роль: не названа у verify
- Сторінки: http://localhost:4203/dev-push
- Що перевірено (перевірено в раунді 2): merged tree збирається на Push; на гілці check.md round 4 PASS.

## Без сторінки (код, скрипти, збірка)

- 🟢 Font Awesome to sprite map · Near-duplicates get the same drawing, never a repurposed one — map друкує `user info map-pin network network ship-wheel user-clock user-tag`; `3` символи user/info/map-pin у спрайті; `0` для user-filled/dharmachakra/sitemap/network-wired/map-marker-alt
- 🟢 One sprite file within the size budget · No duplicate ids, no symbol without a viewBox, no symbol lost — check-icons OK, (c) дублікатів 0, (f) без viewBox 0, 427 унікальних id; `grep -o '<symbol '` = 427 (= 407 + 20, як у плані). `currentColor`: файл однорядковий, `grep -c` дає 1 — за `grep -o` 543 проти 101 на origin/main… (перевірено в раунді 2)
- 🟢 One sprite file within the size budget · No duplicate ids and no symbol without a viewBox — check-icons.mjs на гілці: 427 унікальних id, (c)=0, (f)=0, exit 0; merged tree — на Push (перевірено в раунді 1)
- 🟢 Font Awesome classes are replaced in user-facing templates · Zero Font Awesome classes anywhere — `0` · `0` · «No such file or directory» · `0`. (перевірено в раунді 2)
- 🟢 Font Awesome to sprite map · Every class ever replaced is in map and pending is empty — pending 0, map 89, comm -13 з 7f3359dc0 порожній (перевірено в раунді 1)
- 🟢 Font Awesome to sprite map · Every map value resolves to a sprite symbol — check-icons exit 0, (a)…(f) по 0, символів 427 = 407 + 20. (перевірено в раунді 2)
- 🟢 Font Awesome to sprite map · Filled and outline pairs map to distinct symbols — 10 значень у порядку сценарію (eye-filled, eye, …); 5 -filled символів з currentColor у шляху/колі (перевірено в раунді 1)
- 🟢 Font Awesome to sprite map · A map value with a typo fails the check — `"pencil"`→`"pencl"` у fa-icon-map.json: exit 1, під (d) `fas fa-pen  →  pencl`; непорожній `pending` (`fas fa-foo`): exit 1, під (d) `fas fa-foo  →  still pending`. Базовий запуск exit 0. Правку скасовано, tree id незм… (перевірено в раунді 1)
- 🟢 Icon inventory check script · A Font Awesome class in a template fails the check — додано `<i class="fas fa-pen"></i>` у section-134.component.html: exit 1, (e) `section-134.component.html:108  fas fa-pen`. Правку скасовано, tree id незмінний. (перевірено в раунді 1)
- 🟢 Icon inventory check script · A symbol without a viewBox fails the check — з `<symbol id="settings">` знято viewBox: exit 1, (f) `settings  ←  icons`. Правку скасовано, tree id cd65ade… незмінний. (перевірено в раунді 1)
- 🟢 Icon inventory check script · Sizes report names the heaviest symbols — 30 рядків, total 231506 = stat -c %s (перевірено в раунді 1)
- 🟢 Font Awesome assets are gone · Stored HTML on dev carries no Font Awesome markup — mongodb count read-only = 0 у 9 колекціях (settings, posts, upsales, balance_packages, texts, banners, email_templates, notifications, email_trackings) (перевірено в раунді 1)
- 🟢 Icon host lays out inline-flex · Host rule is declared once in the icon component — inline-flex 1, vertical-align 1, старі селектори в styles.scss не знайдено (перевірено в раунді 1)
- 🟢 Font Awesome assets are gone · Font files, link and config references are gone — No such file · 0 · 0 0 · Deferred CSS порожньо (перевірено в раунді 1)
- 🟢 FontAwesome replacement is measured per named chunk · Step-5 compare records the chunks and the first-load bytes — perf.sh compare READY; compare.md має AC11 з трьома чанками (leads-filters 13.6, comping 22.7+127.8, subscription2 243.8 KB) і причинами; initial KB -0.1 (KEEP), gzip 466.2 → 466.2 NEUTRAL; мережа 58 516 + 6 724 + 2 828… (перевірено в раунді 2)
- 🟢 Font Awesome classes are replaced in user-facing templates · Step-4 routes render no Font Awesome glyph anywhere and every icon from the sprite — PASS (e2e: UI-LEADFEED-PAGE-03) (перевірено в раунді 2)
- 🟢 Legacy svg-icons component is removed · Dead consumers swapped mechanically still compile — check.md round 4 PASS · tree 552d2f691338b7d181cad0b9f82a07fff844ae9e (tsc · lint · suite · build PASS) (перевірено в раунді 2)
- 🟤 Font Awesome assets are gone · Maintenance page has no Font Awesome — grep = 0, inline-svg шестерня є в `.maintenance__icon` (рядок 501, stroke=currentColor). Візуально, розмір/колір і 0 запитів не перевірено. blockquote у maintenance.html немає, тож маска цитати там не рендериться; прави… (перевірено в раунді 2)
