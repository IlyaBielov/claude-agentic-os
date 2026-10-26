## L-063 — `archive --rotate`: доказ відвантаженого раунду переносить скрипт (ISTL-7708 retro-3)
Після мержу раунду 2 кеш лишили («тікет іде далі»), і перед планом раунду 3 main loop переносив артефакти в
scratchpad руками: path-guard відмовив `mv` для `ac-runs.md` / `check.md` / `e2e-runs.tsv` (E91), і ledger-и
раундів 1–2 пролежали в `work/` увесь раунд 3. Те саме вже було в retro-2 Тертя 6, але урок `--rotate` тоді на
гейт не потрапив. Тепер `/dev-close` на шляху «кеш лишаємо» запускає `history.sh archive <KEY> --rotate`: після
копії в `r<N>/` скрипт переносить решту файлів у `r<N>/.work/`, лишаючи `state.md`, `ticket.md`, `research.md`, `git.md`, `attachments/`.
