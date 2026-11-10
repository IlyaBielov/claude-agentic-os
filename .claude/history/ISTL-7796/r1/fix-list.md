## plan · 2026-11-03T10:32:48+02:00

## round 1 — from review · 2026-11-03T11:10:16+02:00
- TC14 · код — Lead Feed → All filters → Property type → the list still shows 2-story (the section is built from the GET /api/leads/params enum, `filters-more.component.html:504`, `multifamilyParam`) → the edit only removed it from `leadsService.typeOfPropertyOptions`, which only Lead Hub reads (`filters-more.component.ts:691`) (очікувалось: no 2-story option in the Lead Feed Property type picker; filter it out of `param.enum` for multifamily on the FE or get the BE enum changed)
closed: implement done · 2026-11-03T11:14:12+02:00
