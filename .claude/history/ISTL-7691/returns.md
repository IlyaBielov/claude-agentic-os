# ISTL-7691 — повернення

Пише лише `history.sh return` / `history.sh mark`.

## R1 · 2026-10-12 · jira · Oleksii Vasylenko · retro-2
- at: 2026-10-12
- round: r1
- link: https://ispeedtolead.atlassian.net/browse/ISTL-7691#lead-hub-no-guard
- text: QualityHub /lead-hub відкривається клієнту без leads_create — редірект на /404 скасовує перша навігація панелі фільтрів (#908 прибрав skipUrlSync)

## R2 · 2026-10-12 · jira · Oleksii Vasylenko · retro-2
- at: 2026-10-12
- round: r1
- link: https://ispeedtolead.atlassian.net/browse/ISTL-7691#lead-hub-provider-deeplink
- text: QualityHub ?provider= deep link: перший × не знімає фільтр, provider лишається в URL (provider не в urlKeys LEAD_HUB_CONFIG)

## R3 · 2026-10-12 · user · Ilya Bielov · not-ours
- at: 2026-10-12T19:10:00+03:00
- round: r2
- text: My Leads /my-leads?provider=<id>: після × на чіпі Provider provider лишається в URL і в запиті до /orders («Коли видаляю провайдера то не видаляється url»)
