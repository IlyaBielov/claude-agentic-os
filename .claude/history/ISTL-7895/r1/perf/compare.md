# ISTL-7895 — до / після

до `5e6d6c7d9` (2026-10-27T09:41:12+02:00) → після `443fe6dcd` (2026-10-29T13:12:11+02:00)

**Вердикт:** KEEP 2 · NEUTRAL 1 · WORSE 6
- KEEP: чанк auto-match-subscription-component -0.4 (0%) · чанк my-leads-module -0.4 (0%)
- WORSE: initial KB +13.1 (+1%) · initial gzip KB +4.9 (+1%) · lazy KB +76.7 (0%) · чанк main-routes +24.1 (+3%) · чанк settings-component +1.9 (+1%) · чанк subscription2-module +0.3 (0%)

## Бандл · bundle · prod build

| метрика | до | після | різниця | вердикт |
|---|---|---|---|---|
| initial KB | 1457.5 | 1470.6 | +13.1 (+1%) | WORSE |
| initial gzip KB | 428.8 | 433.7 | +4.9 (+1%) | WORSE |
| lazy KB | 15481.7 | 15558.4 | +76.7 (0%) | WORSE |
| lazy файлів | 490 | 492 | +2 (0%) | — |
| CSS KB | 95.2 | 95.2 | 0 (0%) | NEUTRAL |

## Ліниві чанки, що змінились (за Names) · bundle · prod build

| чанк | до KB (gzip) | після KB (gzip) | різниця KB | вердикт |
|---|---|---|---|---|
| auto-match-subscription-component | 196.1 (45.8) | 195.7 (45.8) | -0.4 (0%) | KEEP |
| main-routes | 703.1 (184) | 727.2 (189.5) | +24.1 (+3%) | WORSE |
| my-leads-module | 1156.1 (298.2) | 1155.7 (298.1) | -0.4 (0%) | KEEP |
| settings-component | 264 (57.6) | 265.9 (58) | +1.9 (+1%) | WORSE |
| subscription2-module | 213.9 (44) | 214.2 (44) | +0.3 (0%) | WORSE |

▲ vitals/net — dev serve, не prod: доказ — різниця на однаковому стенді. NEUTRAL — це «в межах шуму», не виграш; бандл — prod build, точний: будь-який байт рахується.
