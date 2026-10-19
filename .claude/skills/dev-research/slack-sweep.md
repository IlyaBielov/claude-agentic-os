# The Slack sweep — `/dev-research` step B2 (procedure)

Loaded by the MAIN loop of `/dev-research` when B2 fires (the fan-out is running, or B0 fired but the `slack-sweep` section is missing or older than 24 h). Never by an agent: the Slack and Datadog MCPs are claude.ai connectors that do not propagate into subagents. The text below is step B2 verbatim.

B2. **The Slack sweep — YOURS, never an agent's** (the Slack MCP is a claude.ai connector that does
   not propagate into subagents, so no agent can physically do it). Fire both searches in this same
   message. **When:** the fan-out is running, or B0 fired but the `slack-sweep` section is missing or
   older than 24 h (`research-write.sh <KEY> slack-sweep --age` exits 1 or prints ≥1440 → stale). `--cached` →
   skip. Slack tools unavailable (headless run) → skip silently and say `slack: недоступний` in the
   final message; never block the parse on it.
   Ticket talk is smeared across DMs and private channels (рішення Sergey у DM, QA-коменти від
   Danylo, деплої через Stanislav, грумінг у #istl-grooming) — Jira never sees it.
   - **Two searches, fired together** (`slack_search_public_and_private`, `limit: 20`,
     `include_context: false`, `sort: "timestamp"`) — the KEY alone misses the real conversation,
     because people discuss a feature by NAME long before anyone pastes the key:
     1. `query: "<KEY>"` — exact mentions. Hits are **confirmed** for this ticket.
     2. `query: <2–4 distinctive words from the ticket title>` — e.g. `ISTL-7388 "Closer program
        toast"` → `closer program toast`. Drop generic words (fix, bug, add, page, button, UI,
        update) and Jira-isms; if fewer than two distinctive words remain, SKIP this search
        (`filter`/`mobile` alone returns the whole workspace). Hits are **unconfirmed** — same
        feature area, possibly a different ticket.
   - **Two bot feeds, fired in the same message** (2026-10-05, the user's pick). Both are bot-only
     channels, so the two searches above never see them (`include_bots` defaults to false):
     3. **Deploys** — `slack_search_public_and_private`, `keywords: ["<KEY>"]`,
        `filters: "in:<#C09EW8CP8RM>"` (#alerts-product-dev), `include_bots: true`, `limit: 10`,
        `sort: "timestamp"`. Each GitHub Actions post names `DEV|PRODUCTION · <service>`, the version
        (`dev-v1745`, `v18.18.2`), the merge author and its `Tasks in this deploy`. It answers «is this
        ticket already on dev / in prod, and from whose branch» — a second dev's branch deploying the
        same KEY is a signal. When the ticket names a BE dependency key (a `blocks` / `is blocked by` /
        sub-task with a BE summary in the `related` slice), run ONE more search 3 for that key: «BE
        merged» in Jira ≠ deployed to dev.
     4. **Prod errors** — `slack_read_channel`, `channel_id: C0C5QSLHZB8` (#production-errors),
        `limit: 2`: the Datadog daily `Prod HTTP errors` + `Prod backend errors` digests. Keep only the
        rows whose endpoint path the ticket touches — named in `ticket.md`, or called by the FE service
        of the ticket's area (`claude-db.sh endpoints` / `uses`). No match → no lines; never copy the
        whole digest.
        **Drill-down — the claude.ai Datadog connector, only on a match** (main loop only, like
        Slack; ≤1 call per matched endpoint, ≤2 per run). `aggregate_spans` over `now-1d` with
        `query: env:production @http.url_details.path:"<path>" @http.status_code:<code>` and
        computes `COUNT *` · `CARDINALITY @http.client_ip` · `P50 @duration`. That tells «one client
        hammering» from «everyone hits it» and a timeout (a flat p50) from a crash. The line then
        ends `— <n> запитів від <k> клієнтів, p50 <s> с`. ⛔ Never write IPs, user agents, emails or
        any other client identity into `research.md`: cardinality only. Connector unavailable → the
        digest row alone.
   - **Dedupe** by permalink/timestamp; a message found by both is a search-1 hit.
   - **Mark, don't merge:** every search-2-only line starts with `~ ` — the reader must be able to
     tell «про цей тікет» from «схоже, про цю фічу». Drop a search-2 hit that is clearly about
     something else rather than padding the file with noise.
   - **Thread expansion — at most 2, only for decision-bearing hits.** A line that reads as a
     decision, an objection or an open question and HAS replies is worth one `slack_read_thread`:
     the answer usually IS the decision, and search only ever returns the parent. Never expand more
     than 2 and never expand a bot post — that is the speed budget. A thread's outcome collapses
     into its ONE line («…у треді Sergey підтвердив: беремо варіант B»).
   - Do NOT paginate, do NOT run further variant queries. Two searches + the two feeds (+ ≤1 BE-key
     deploy search) + ≤2 threads is the ceiling.
   - **Distill → the `slack-sweep` section** (replace; fixed format — `jira-ctx-changed.sh` hashes it,
     the `slack` verdict reads it), piped into `bash .claude/scripts/jira/research-write.sh <KEY> slack-sweep`:
     ```
     searched: <ISO>
     queries: "<KEY>" · "<keyword query>"   # друга — тільки якщо її запускали
     results: <n raw hits> (<n> за ключем, <n> за назвою)
     threads: <n розкритих тредів>
     ### Згадки (нові → старі)
     - <YYYY-MM-DD> · <#канал | DM: <хто з ким>> · **<автор>**: <суть одним рядком — рішення/факт/питання; коротка цитата мовою оригіналу>
     - ~ <YYYY-MM-DD> · <#канал> · **<автор>**: <те саме, але знайдено за назвою фічі — ключа в повідомленні немає>
     ### Деплої (#alerts-product-dev)          # блок — лише коли є хіти
     - <YYYY-MM-DD> · DEV|PRODUCTION · <service> `<version>` · <автор мержу> — <рядок із Tasks in this deploy>
     ### Прод-помилки (#production-errors, звіт <YYYY-MM-DD>)   # блок — лише коли ендпоінт збігся
     - `<код>` ×<n>/24 год · <service> `<METHOD path>` — <чим це стосується тікета>
     ```
     ≤15 lines, newest first; collapse same-thread chatter into one line; a bare link-drop still
     earns one line («шле лінк на Jira-комент») — it shows WHO was pinging. **DROP bot messages**
     (the Jira app's DM notifications, GitHub PR bots) — they mirror what `jira-fetch.sh` already wrote
     and carry zero off-Jira signal. The two feeds (searches 3–4) are the only bot posts kept, each
     in its own block — the deploy feed and Datadog are facts Jira does not have. 0 human hits → still write the file (`results: 0`, body
     «Згадок у Slack немає.») so the 24 h clock has something to read. Author names exactly as Slack
     shows them (`.claude/team/team.json` is the identity map when a role matters). Never paste
     tokens, creds or unrelated PII.
   - The human sees Slack through your `slack` verdict's `→` line in the report (the file itself stays
     on disk); the agent folds material Slack facts into its judgment per its own instructions (it reads the file at judgment time,
     well after your write lands).
