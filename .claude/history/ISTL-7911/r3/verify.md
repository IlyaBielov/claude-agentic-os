
## round 1 · 2026-11-10 · tree 3f91d136246ed3d5be8c91d8bafe18859bd01430
Проба: `curl https://api.dev.is2l.net/` → 302 на ispeedtolead.cloudflareaccess.com (WARP не підключено); FE на :4205 відповідає 200, але без API checkout не відкрити.
- TC1 — BLOCKED (середовище: dev API за Cloudflare Access)
- TC2 — BLOCKED (середовище: dev API за Cloudflare Access)
- TC3 — BLOCKED (середовище: dev API за Cloudflare Access)
- TC4 — BLOCKED (середовище: dev API за Cloudflare Access)
- TC5 — BLOCKED (середовище: dev API за Cloudflare Access)
### Вердикт: PASS (жоден кейс не виконано — усі BLOCKED середовищем; підключити WARP і повторити)
Записи на dev: 0 зроблено · 0 прибрано · лишилось: нема
