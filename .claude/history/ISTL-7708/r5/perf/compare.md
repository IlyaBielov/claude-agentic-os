# ISTL-7708 — до / після

до `7f3359dc0` (2026-10-26T17:44:41+02:00) → після `d7cef7c09` (2026-10-26T18:13:32+02:00)

**Вердикт:** KEEP 2 · NEUTRAL 1 · WORSE 3
- KEEP: initial KB -0.1 (0%) · CSS KB -0.1 (0%)
- WORSE: lazy KB +7.6 (0%) · чанк settings-component +1.5 (+1%) · чанк subscription2-module +0.1 (0%)

## Бандл · bundle · prod build

| метрика | до | після | різниця | вердикт |
|---|---|---|---|---|
| initial KB | 1666.5 | 1666.4 | -0.1 (0%) | KEEP |
| initial gzip KB | 466.2 | 466.2 | 0 (0%) | NEUTRAL |
| lazy KB | 14908.6 | 14916.2 | +7.6 (0%) | WORSE |
| lazy файлів | 462 | 462 | 0 (0%) | — |
| CSS KB | 97.9 | 97.8 | -0.1 (0%) | KEEP |

## Ліниві чанки, що змінились (за Names) · bundle · prod build

| чанк | до KB (gzip) | після KB (gzip) | різниця KB | вердикт |
|---|---|---|---|---|
| settings-component | 261.1 (57.1) | 262.6 (57.3) | +1.5 (+1%) | WORSE |
| subscription2-module | 214.7 (44.2) | 214.8 (44.2) | +0.1 (0%) | WORSE |

## Відстежувані модулі (PERF_TRACK, KB модуля в чанку) · bundle · prod build

| модуль | до | після |
|---|---|---|
| `shared/components/leads-filters/` | chunk-BsUoCwLc.js 13.6 KB | chunk-CkGaX4Wx2.js 13.6 KB |
| `pages/comping/` | chunk-BUyIabMY.js 22.7 KB, chunk-Ba1NBiLJ2.js 127.8 KB | chunk-CsxPeFxx.js 22.7 KB, chunk-DJbWMEuB.js 127.8 KB |
| `subscription2/` | subscription2-module 243.8 KB, chunk-C0XlaO582.js 71.4 KB, chunk-CXXG5rN92.js 43 KB, chunk-DFG6oA8e2.js 1.8 KB | chunk-B_blY81_.js 43 KB, chunk-D6QRQXlO2.js 71.4 KB, chunk-DfGURKbP.js 1.8 KB, subscription2-module 243.8 KB |

▲ vitals/net — dev serve, не prod: доказ — різниця на однаковому стенді. NEUTRAL — це «в межах шуму», не виграш; бандл — prod build, точний: будь-який байт рахується.

## AC11 — три чанки і перше завантаження (крок 5)

| що | до | після | чому |
|---|---|---|---|
| `shared/components/leads-filters/` | 13.6 KB | 13.6 KB | FA-байти в чанках ніколи не лежали — шрифт і `all.min.css` вантажились `<link>` з `index.html` (`r2/perf/compare.md:26-28`) |
| `pages/comping/` | 22.7 + 127.8 KB | 22.7 + 127.8 KB | те саме; мінус чанка дав крок 2 (svg-icons 191.1 KB зник, lazy −172.9 KB) |
| `subscription2/` | 243.8 KB | 243.8 KB | те саме |
| initial gzip KB | 466.2 | 466.2 | NEUTRAL — `<i class="fa…">` → `<app-icon>` бандл не міняє |
| мережа, кожна сторінка | 58 516 + 6 724 + 2 828 = 68 068 Б | 0 | `all.min.css`, `fa-solid-900.woff2`, `fa-regular-400.woff2` більше не запитуються (AC9, `UI-LEADFEED-PAGE-04`) |

Зведено по тікету: крок 2 — svg-icons чанк −191.1 KB, lazy −172.9 KB; крок 4 — +0.1 KB; крок 5 — −68 068 Б мережі на кожному першому завантаженні. ⚠ Цей розділ дописано руками: `perf.sh compare` його стирає — перевіряти grep-ом, не перезапуском.
