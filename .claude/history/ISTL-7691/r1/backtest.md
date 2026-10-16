# Backtest anchors — ISTL-7691 r1

Written by `history.sh backtest anchor`; graded by `history.sh backtest grade` (case-insensitive, per line). An anchor must match only a plan that genuinely addresses the escape.

- A2 | re: \?provider=[^\n]{0,200}(×|chip|чіп|remov|clear|знім|зня)|(×|chip|чіп|remov|clear|знім|зня)[^\n]{0,200}\?provider= | why: R2 — the legacy ?provider= alias is dropped from the URL by ONE × on the Provider chip (write side, not only read)
- A3 | re: (without|lacks?|no|без|нема\w*)\W{1,4}`?leads_create[^\n]{0,240}(redirect|/404|редірект|потрапляє на|lands on)|(redirect|/404|редірект)[^\n]{0,240}(without|lacks?|no|без|нема\w*)\W{1,4}`?leads_create|ilya-wholesaler[^\n]{0,200}/lead-hub[^\n]{0,200}(redirect|/404|/leads\b|редірект) | why: R1 — a user without leads_create on /lead-hub is still redirected after the filter panel first navigates (removing [skipUrlSync])
