# ISTL-7708 — до / після

до `7db69762b` (2026-10-26T11:01:55+02:00) → після `7db69762b` (2026-10-26T11:26:01+02:00)

**Вердикт:** KEEP 1 · NEUTRAL 0 · WORSE 7
- KEEP: initial gzip KB -0.1 (0%)
- WORSE: initial KB +0.1 (0%) · lazy KB +6 (0%) · CSS KB +1 (+1%) · чанк auto-match-subscription-component +0.1 (0%) · чанк main-routes +0.1 (0%) · чанк my-leads-module +0.1 (0%) · чанк subscription2-module +0.1 (0%)

## Бандл · bundle · prod build

| метрика | до | після | різниця | вердикт |
|---|---|---|---|---|
| initial KB | 1666.4 | 1666.5 | +0.1 (0%) | WORSE |
| initial gzip KB | 466.3 | 466.2 | -0.1 (0%) | KEEP |
| lazy KB | 14901.9 | 14907.9 | +6 (0%) | WORSE |
| lazy файлів | 462 | 462 | 0 (0%) | — |
| CSS KB | 96.9 | 97.9 | +1 (+1%) | WORSE |

## Ліниві чанки, що змінились (за Names) · bundle · prod build

| чанк | до KB (gzip) | після KB (gzip) | різниця KB | вердикт |
|---|---|---|---|---|
| auto-match-subscription-component | 195.6 (45.7) | 195.7 (45.8) | +0.1 (0%) | WORSE |
| main-routes | 699.1 (182.9) | 699.2 (182.9) | +0.1 (0%) | WORSE |
| my-leads-module | 1155.9 (298.1) | 1156 (298.1) | +0.1 (0%) | WORSE |
| subscription2-module | 214.6 (44.2) | 214.7 (44.2) | +0.1 (0%) | WORSE |

▲ vitals/net — dev serve, не prod: доказ — різниця на однаковому стенді. NEUTRAL — це «в межах шуму», не виграш; бандл — prod build, точний: будь-який байт рахується.
