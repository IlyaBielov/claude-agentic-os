## titanium · /titanium → /homepage?page=1 · guest · 2026-11-09T09:12:46Z
target: design/target-titanium-1280.png (Jira ISTL-7958_AC-3_TC-3.4_RETEST_control-plain.png — як має виглядати сторінка RJ після фіксу) · 390: нема (SCSS aff-header-rj має @media — шот 390 без макета)
before: пропущено — тікет повернувся, worktree уже містить код раунду 1 (гілка в dev); «before» зміненого коду — не «before». «after» на Review судиться проти target і design/shots.json.
components: app-aff-header-rj — src/app/pages/homepage2/homepage2-banner/components/aff-header-rj/aff-header-rj.component.{ts,html,scss} · app-homepage-banner (@switch headerKind: rj | default | pending | ab-a | ab-b | legacy) — …/components/homepage-banner/homepage-banner.component.html · код афіліата зберігає app-not-found — src/app/shared/components/not-found/not-found.component.ts:36-37 (router.url.slice(1).split('/')[0] — хвіст після «?» лишається в коді) · перевірка RJ — …/homepage2-banner/aff-header-variant.ts:62-66 (строге порівняння з TITANIUM) · localStorage: stl-auth-promocode={code,expired}
tokens: — (сторінки з zip-макетів уже в коді раунду 1; нових токенів не потрібно)
not in the mockup: стан «chunk варіанта A/B не завантажився» (@defer без @error → порожній .aff-header-reserve ~700px) — макета немає; шотом не дістати (потрібен варіант GrowthBook + збій chunk) → перевіряти юніт-тестом або page.route на chunk у verify · мобільна 390 для RJ — макета немає
conflicts: варіанти обіцяють «$100 bonus», ISTL-7957 (бонус) — Won't Do; Ілля питає Natalia 09.11 — до відповіді текст не чіпаємо

## titanium-query · /titanium?utm_source=qa&fbclid=qa7958 · guest · 2026-11-09T09:12:46Z
target: той самий design/target-titanium-1280.png — QA (Artem 09.11, TC-3.4): з параметрами має бути та сама сторінка RJ, зараз відкривається стара сторінка-конструктор, у полі коду «titanium?utm_source=…»
before: пропущено (див. вище)
components: ті самі; дефект у not-found.component.ts:36 — код = «titanium?utm_source=qa&fbclid=qa7958»
not in the mockup: числове посилання /743708 (TC-3.6) — має відкривати ту саму сторінку RJ; QA-шот attachments/34443_…TC-3.6_path_FAIL.png
