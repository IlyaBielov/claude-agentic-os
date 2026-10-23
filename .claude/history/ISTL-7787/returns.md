# ISTL-7787 — повернення

Пише лише `history.sh return` / `history.sh mark`.

## R1 · 2026-10-09 · dm · Dmytro Ovcharenko · retro-1
- at: 2026-10-09T11:16:25Z
- round: r1
- link: https://github.com/iSpeedToLead/ispeedtolead-fe/pull/909
- text: Year built: рік не можна надрукувати в Min/Max (1 → 1900, далі 19009 → 2010); Min 1920 / Max 2005 скидають фільтр або додають <1900

## R2 · 2026-10-13 · dm · Dmytro Ovcharenko · retro-1
- at: 2026-10-13T15:18:28Z
- round: r1
- link: https://coo-op35298.slack.com/archives/D0ASVTWA53J/p1791904708594899?thread_ts=1791544585.970669&cid=D0ASVTWA53J
- text: а ти поправив це? Я в інпути нічого вести не можу, воно просто скидає цифри — після мержу 7787 у свою гілку

## R3 · 2026-10-21 · jira · Oleksii Vasylenko · open
- at: 2026-10-21T09:00:00Z
- round: r2
- link: https://ispeedtolead.atlassian.net/browse/ISTL-7787
- text: Спільний range-компонент: Max усередині останнього скінченного бакета відсікає відкритий бакет (Years of ownership 40→50 без 50+, Lot size 15→20 без 20+); після Reset all у Min лишається 0, набір 2,5 дає 02/025
