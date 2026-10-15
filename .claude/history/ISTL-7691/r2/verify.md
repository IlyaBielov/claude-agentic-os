## round 1 · 2026-10-12T14:16:12.402Z · tree 124c6831237778cb8f90ec35b672a5a20563259b
<!-- opened by ac-ledger.sh: drive 3 · carry 0 · skipped 0 — verdicts are appended below -->
### Acceptance criteria
- ⏳ QualityHub route is gated by the leads_create credential · Client is redirected before the page mounts — not yet tested
- ⏳ QualityHub route is gated by the leads_create credential · Admin still reaches the page — not yet tested
- ⏳ A deep-link alias key is consumed at the first URL write · Deep link from the provider page round-trips in the browser — not yet tested

#### Round 1 verdicts (verify agent)
- [x] QualityHub route is gated by the leads_create credential · Client is redirected before the page mounts — PASS: wholesaler (ilya-wholesaler) goto /lead-hub → settled on /leads?page=1 (not game-mode, no unholded param), zero /leads/admin requests, no panel.
- [x] QualityHub route is gated by the leads_create credential · Admin still reaches the page — PASS: admin goto /lead-hub → /lead-hub?page=1, panel rendered, exactly one POST /api/leads/admin.
- [x] A deep-link alias key is consumed at the first URL write · Deep link from the provider page round-trips in the browser — PASS: /lead-hub?provider=699376… → /lead-hub?page=1&providers=69937630d00985778225f8a6, chip «Provider: Hack provider»; one × click → chip gone, URL /lead-hub?page=1, a second /leads/admin request fired.
### Console / network
- clean for these pages (only localhost:4200 favicon refused, 404 custom_html_banner_active, 502 cart/summary, Optibase vite warnings — unrelated). Note: state-load merges localStorage, so switching roles needs localStorage.clear() first.
### Verdict: PASS (3/3 tested)
