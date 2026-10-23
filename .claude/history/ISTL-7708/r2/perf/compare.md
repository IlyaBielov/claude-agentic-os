# ISTL-7708 — до / після

до `4f071c722` (2026-10-20T11:22:37+03:00) → після `4f071c722` (2026-10-20T11:41:36+03:00)

## Бандл

| метрика | до | після | різниця |
|---|---|---|---|
| initial KB | 1666.4 | 1666.4 | 0 (0%) |
| initial gzip KB | 466.3 | 466.3 | 0 (0%) |
| lazy KB | 15080 | 14907.1 | -172.9 (-1%) |
| lazy файлів | 462 | 461 | -1 (0%) |
| CSS KB | 96.9 | 96.9 | 0 (0%) |

## Ліниві чанки, що змінились (за Names)

| чанк | до KB (gzip) | після KB (gzip) | різниця KB |
|---|---|---|---|
| main-routes | 700.4 (183) | 699.1 (182.9) | -1.3 (0%) |

## Відстежувані модулі (PERF_TRACK, KB модуля в чанку)

| модуль | до | після |
|---|---|---|
| `src/app/shared/components/svg-icons/` | chunk-ao52uWvi2.js 191.1 KB | нема в бандлі |
| `src/app/pages/comping/` | chunk-CFcEWuvp.js 127.5 KB, chunk-a88mMhLh.js 22.7 KB | chunk-BzVKbe8i2.js 127.8 KB, chunk-Cz0pKVM82.js 22.7 KB |
| `src/app/shared/components/leads-filters/` | chunk-Cc84Ye3l2.js 13.6 KB | chunk-DjitrB9F2.js 13.6 KB |
| `src/app/pages/subscription2/` | chunk--jxf9sIc.js 43 KB, chunk-CdSuOmAA.js 71.1 KB, subscription2-module 243.6 KB, chunk-nptqPx3f.js 1.8 KB | subscription2-module 243.6 KB, chunk-C6TV_qZ92.js 43 KB, chunk-DiQystzk2.js 1.8 KB, chunk-DpBFqiR12.js 71.1 KB |

▲ vitals/net — dev serve, не prod: доказ — різниця на однаковому стенді. TBT/LCP коливаються ±10–15% між прогонами; менша різниця — шум.
