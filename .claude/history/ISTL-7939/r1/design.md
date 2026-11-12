# ISTL-7939 — дизайн

Мокапів немає (0 вкладень, без Figma / pen). Рішення research-гейту: UI за зразком наявних warm-transfer полів програми.

## program-wt · /auto-match/6ae5ccaf8f51923e0f6815d9 · admin · 2026-11-10T08:39:18Z
target: немає — людина (research gate): за зразком warm-transfer-program-fields
before: design/shots/before/program-wt--default--1280.png
components: app-warm-transfer-program-fields — src/app/pages/subscription2/subscription2-admin/warm-transfer-program-fields/warm-transfer-program-fields.component.{ts,html} · хост: app-subscription2-admin (subscription2-admin.component.html:199) · reused: mat-slide-toggle, app-warm-transfer-terms-popover
сюди: тогл «Limit regular sales» + поле «Regular leads between warm transfers», лічильник «X of N», «paused until …» (AC 11–13); блок видно лише коли warm transfer увімкнено
not in the mockup: усе — розкладка нового тогла/поля, вигляд лічильника й паузи, помилка валідації → питання для плану
conflicts: —

## settings-wt · /settings → AutoMatch → Warm transfer · admin · 2026-11-10T08:39:18Z
target: немає
before: немає — блок у двох згорнутих expansion-panel (settings.component.html «AutoMatch» → fpm-settings «Warm transfer»), design-shots.sh не розкриває панелі; судиться без знімка
components: app-warm-transfer-settings — src/app/pages/admin/settings/fpm-settings/warm-transfer-settings/warm-transfer-settings.component.{ts,html} (form-row form-row-2, mat-form-field як «Price») · сюди: «Regular-sales limit timeout, minutes» (AC 14)
not in the mockup: усе → за зразком поля Price
conflicts: —

## skip reason (без екрана)
src/app/core/services/warm-transfer/warm-transfer.copy.ts — WARM_TRANSFER_SKIP_REASON_LABELS: людська назва для warm_transfer_quota (AC 15); показується у warm-transfer-admin-details на сторінці замовлення.
