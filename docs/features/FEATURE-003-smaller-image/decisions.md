---
id: FEATURE-003
created: 2026-12-02
---

# A smaller box image — Decisions

> The decision ledger for stakeholders. Every idea-branch is a row with exactly one **state**. Rows are never deleted — `removed` is a state, not a deletion — so the ledger stays auditable.

## Decisions

| ID | Decision | State | Rationale | Date | By | → Tasks |
|----|----------|-------|-----------|------|----|---------|
| D1 | Measure the image layer by layer before changing anything, and record the before/after size of every change | proposed | The savings so far are estimates; measuring first shows which changes are worth doing | — | — | — |
| D2 | Remove waste that changes nothing the box can do: files stored twice by ownership changes in separate steps, build-only tools left behind by the web-search extension, download caches, and sending unneeded files (such as the git history) to the build | proposed | Estimated 200–450 MB together; no user-visible change, so it can be offered to the original project directly | — | — | — |
| D3 | The .NET SDK becomes an on/off option when building the box, on by default | proposed | About 700 MB saved for boxes that turn it off; on by default so nobody's box changes unless they choose | — | — | — |
| D4 | Install system packages without their optional extras and drop one unused helper package | proposed | Estimated 100–200 MB, but it changes what the box contains for everyone; prepared and measured on this fork, offered upstream only after the maintainer agrees. Caution: the box's DeepSeek tuning command needs Python, which today arrives only through that helper package, so Python must then be installed on purpose | — | — | — |
| D5 | Rarely used tools (a file manager, scripting and SSH helpers, an older terminal multiplexer, an XML tool) become an on/off option, on by default | proposed | Small saving (20–50 MB); low priority; nobody's box changes unless they choose | — | — | — |

_`Date` and `By` stay `—` until `/feature decide` stamps a verdict — they record **when/who decided**, not when the row was created (creation is in the History log)._

**States:** `proposed` (fresh from grill, awaiting decision) · `approved` (build it) · `deferred` (not now — note unblock condition) · `changed` (approved but altered — record the delta) · `removed` (rejected / out of scope).

Only `approved` and `changed` rows generate tasks at `/feature decompose`. No row is terminal: a `deferred`/`removed` decision overturned by later evidence (incl. production feedback) is **reopened** by adding a *new* `proposed` row that links the superseded one — the old row is never deleted.

## History log

> Append-only. Every state change gets a dated line with the reason — this is the "why it changed", not just the current value.

- 2026-12-02 — feature created; decisions seeded as `proposed` from the grill-me interview.
