## leadfeed-ai · /leads · wholesaler · 2026-11-09T12:35:02Z
target: мокапа нема — еталон: нинішній рядок фільтрів Classic-режиму (критерії тікета «як у Classic») · 390: before є
before: design/shots/before/leadfeed-ai--default--1280.png · design/shots/before/leadfeed-ai--default--390.png (AI-режим, пошуку не було: видно лише AI-поле, перемикач режимів і Saved filters — рядка State / County / Status і «More Filters» нема; це і є баг)
components: app-search-filters — src/app/modules/search-filters/search-filters.component.{ts,html,scss}; рядок — .search-filters__classic (у .search-filters__filters всередині .search-filters__container--filter); компактна панель — .search-filters__compact-filters; плаваюча пілюля — showFloatingActions (FiltersFloatingComponent) · reused: FiltersSearchComponent, SavedFiltersComponent, FiltersComponent, SelectedFiltersComponent, FiltersBottomComponent
tokens: — · sizes: як у Classic-режимі (нічого нового не малюємо)
not in the mockup: усе — мокапа нема; стани «після AI-пошуку», «скрол / компактна панель» на 390 — перевіряє verify, не знімок
conflicts: —

## mycrm · /my-leads · wholesaler · 2026-11-09T12:35:02Z
target: без змін (критерій «Orders / MyCRM — без візуальних змін»)
before: design/shots/before/mycrm--default--1280.png (пошук за іменем + State / Contract status / All filters)
components: app-search-filters (той самий компонент, інший конфіг сторінки)
not in the mockup: —
conflicts: —
