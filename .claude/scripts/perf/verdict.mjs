// verdict.mjs — one before → after number turned into KEEP / NEUTRAL / WORSE. Imported by compare.mjs (and its
// selftest). WHY: compare.md printed only deltas and a «±10–15 %» footnote, so a 3 % change read like a result;
// a neutral change is not a win and a number without its source is not a measurement.
//   bundle (prod build, deterministic) — exact: any byte smaller is KEEP, equal NEUTRAL, bigger WORSE
//   lab (dev serve vitals / network)   — noisy: inside the band → NEUTRAL; the band is max(NOISE_MIN %, the
//                                        spread of that metric's own runs, before or after) — rules/measurement.md § Noise
// Lower is better for every metric compare.md judges (bytes, ms, requests, errors).
export const NOISE_MIN = 10;
export const SRC = { bundle: 'bundle · prod build', lab: 'lab · dev serve' };

export function verdict(before, after, { exact = false, band = NOISE_MIN } = {}) {
  if (before == null || after == null) return { v: null, pct: null, band };
  const pct = before ? ((after - before) / before) * 100 : (after === before ? 0 : Infinity);
  if (exact) return { v: after < before ? 'KEEP' : after > before ? 'WORSE' : 'NEUTRAL', pct, band: 0 };
  if (Math.abs(pct) <= band) return { v: 'NEUTRAL', pct, band };
  return { v: after < before ? 'KEEP' : 'WORSE', pct, band };
}

// the spread of one metric over a label's runs, as % of their median: (max − min) / median
export function spreadPct(runs, key) {
  const v = (runs || []).map(r => r?.[key]).filter(x => typeof x === 'number').sort((a, b) => a - b);
  if (v.length < 2) return 0;
  const med = v[Math.floor((v.length - 1) / 2)];
  return med ? ((v[v.length - 1] - v[0]) / med) * 100 : 0;
}

export const bandOf = (runsBefore, runsAfter, key) =>
  Math.max(NOISE_MIN, Math.round(spreadPct(runsBefore, key)), Math.round(spreadPct(runsAfter, key)));

export function tally(list) {
  const n = k => list.filter(x => x.v === k).length;
  return `KEEP ${n('KEEP')} · NEUTRAL ${n('NEUTRAL')} · WORSE ${n('WORSE')}`;
}
