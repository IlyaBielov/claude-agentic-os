# Backtest anchors — ISTL-7787 r1

Written by `history.sh backtest anchor`; graded by `history.sh backtest grade` (case-insensitive, per line). An anchor must match only a plan that genuinely addresses the escape.

- A1 | re: (по одній цифрі|по цифрі|digit by digit|one digit at a time|key[- ]by[- ]key|per[- ]key(stroke)?|each keystroke|after each key|pressSequentially|userEvent\.type) | why: R1a — Min/Max typed key by key (one input event per digit) must keep the typed year
- A2 | re: \b19(0[1-9]|[1-4][0-9])\b[^\n]*\b1900-1950\b|\b1900-1950\b[^\n]*\b19(0[1-9]|[1-4][0-9])\b[^\n]*(typ|набира|вводи|enter)|\b200[1-9]\b[^\n]*\b2000-2010\b|\b2000-2010\b[^\n]*\b200[1-9]\b | why: R1b — a typed year inside an edge bucket (Min 1920 alone → from 1900-1950, Max 2005 → to 2000-2010) keeps that bucket, filter not dropped
