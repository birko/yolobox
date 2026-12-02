---
id: FEATURE-001
created: 2026-12-02
---

# Lifecycle skills inside the box — Decisions

> The decision ledger for stakeholders. Every idea-branch is a row with exactly one **state**. Rows are never deleted — `removed` is a state, not a deletion — so the ledger stays auditable.

## Decisions

| ID | Decision | State | Rationale | Date | By | → Tasks |
|----|----------|-------|-----------|------|----|---------|
| D1 | Installing the skills is an on/off option, off by default; the owner can also point it at a different copy of the repository or a fixed version | proposed | Boxes of people who don't use the skills behave exactly as today, which keeps the change easy to offer back to the original project | — | — | — |
| D2 | The box downloads the skills repository on first start and updates it on every later start, then runs its Claude and pi installers | proposed | The repository is public, so no credentials are needed; the installers are safe to re-run | — | — | — |
| D3 | The downloaded repository is kept in the box's persistent area, next to the agents' saved settings | proposed | A restart only needs an update instead of a full download, and the skill links keep working after the box is rebuilt | — | — | — |
| D4 | When the option is on, pi uses the lifecycle versions of grill-me, tdd and code-review; the versions pi ships with are set aside, not deleted | proposed | The same workflow then behaves the same in Claude Code and pi | — | — | — |
| D5 | If the download or update fails, the box still starts, says what failed, and shows a one-line command that retries it | proposed | A network hiccup should not stop the box, but the user must know and be able to fix it without restarting | — | — | — |
| D6 | The Birko-specific skills are not included | proposed | They live in a separate repository; can be added later as their own feature | — | — | — |

_`Date` and `By` stay `—` until `/feature decide` stamps a verdict — they record **when/who decided**, not when the row was created (creation is in the History log)._

**States:** `proposed` (fresh from grill, awaiting decision) · `approved` (build it) · `deferred` (not now — note unblock condition) · `changed` (approved but altered — record the delta) · `removed` (rejected / out of scope).

Only `approved` and `changed` rows generate tasks at `/feature decompose`. No row is terminal: a `deferred`/`removed` decision overturned by later evidence (incl. production feedback) is **reopened** by adding a *new* `proposed` row that links the superseded one — the old row is never deleted.

## History log

> Append-only. Every state change gets a dated line with the reason — this is the "why it changed", not just the current value.

- 2026-12-02 — feature created; decisions seeded as `proposed` from the grill-me interview.
