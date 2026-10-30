# istl-cockpit register.tsx — rationale

## L-093 — one cockpit instance per process (ISTL-7911 retro-1)
After `/reload-plugins` the conversation went on under a new session id (`e84cebcf`) while the old module kept
writing the heartbeat for `b81daa50`: the pane showed the ticket «в іншій сесії», the person asked what broke
(E13–E17), `/dev-implement` refused («ISTL-7911 уже веде інша сесія», E21) and the work moved to a third session
(E22–E23). ~10 min. `register` reset its own `timer = undefined` without cancelling the previous module's timer, which
lived in the old module's scope. Now `boot` leaves `{ timer, claim }` on `globalThis.__istlCockpit`; the next
`register` cancels that timer and the next `boot` removes that claim before its first heartbeat.

Caveat: the engine (2.1.312, plugin-authoring `reference.md`) says a reload runs `register` «in a fresh environment
and the previous environment's timers are dropped»; where that holds, `globalThis` is not shared and the descriptor
is a no-op. The `claude plugin test` kit runs the module in an environment the test file cannot reach (and re-
serializes inline plugins into another), so the two-register fixture could not be written there.
