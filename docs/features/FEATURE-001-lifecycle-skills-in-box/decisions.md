---
id: FEATURE-001
created: 2026-12-02
---

# Lifecycle skills inside the box — Decisions

> The decision ledger for stakeholders. Every idea-branch is a row with exactly one **state**. Rows are never deleted — `removed` is a state, not a deletion — so the ledger stays auditable.

## Decisions

| ID | Decision | State | Rationale | Date | By | → Tasks |
|----|----------|-------|-----------|------|----|---------|
| D1 | Installing the skills is an on/off option, off by default; the owner can also point it at a different copy of the repository or a fixed version | approved | Boxes of people who don't use the skills behave exactly as today, which keeps the change easy to offer back to the original project | 2026-12-02 | František Bereň (owner) | TASK-004 |
| D2 | The box downloads the skills repository on first start and updates it on every later start, then runs its Claude and pi installers | approved | The repository is public, so no credentials are needed; the installers are safe to re-run | 2026-12-02 | František Bereň (owner) | TASK-004 |
| D3 | The downloaded repository is kept in the box's persistent area, next to the agents' saved settings | approved | A restart only needs an update instead of a full download, and the skill links keep working after the box is rebuilt | 2026-12-02 | František Bereň (owner) | TASK-004 |
| D4 | When the option is on, pi uses the lifecycle versions of grill-me, tdd and code-review; the versions pi ships with are set aside, not deleted | approved | The same workflow then behaves the same in Claude Code and pi | 2026-12-02 | František Bereň (owner) | TASK-005 |
| D5 | If the download or update fails, the box still starts, says what failed, and shows a one-line command that retries it | approved | A network hiccup should not stop the box, but the user must know and be able to fix it without restarting | 2026-12-02 | František Bereň (owner) | TASK-004 |
| D6 | The Birko-specific skills are not included | approved | They live in a separate repository; can be added later as their own feature | 2026-12-02 | František Bereň (owner) | — |

_`Date` and `By` stay `—` until `/feature decide` stamps a verdict — they record **when/who decided**, not when the row was created (creation is in the History log)._

**States:** `proposed` (fresh from grill, awaiting decision) · `approved` (build it) · `deferred` (not now — note unblock condition) · `changed` (approved but altered — record the delta) · `removed` (rejected / out of scope).

Only `approved` and `changed` rows generate tasks at `/feature decompose`. No row is terminal: a `deferred`/`removed` decision overturned by later evidence (incl. production feedback) is **reopened** by adding a *new* `proposed` row that links the superseded one — the old row is never deleted.

## History log

> Append-only. Every state change gets a dated line with the reason — this is the "why it changed", not just the current value.

- 2026-12-02 — feature created; decisions seeded as `proposed` from the grill-me interview.
- 2026-12-02 — D1 proposed → approved (per František Bereň (owner))
- 2026-12-02 — D2 proposed → approved (per František Bereň (owner))
- 2026-12-02 — D3 proposed → approved (per František Bereň (owner))
- 2026-12-02 — D4 proposed → approved (per František Bereň (owner))
- 2026-12-02 — D5 proposed → approved (per František Bereň (owner))
- 2026-12-02 — D6 proposed → approved (per František Bereň (owner))
- 2026-12-02 — D1 (approved) decomposed → TASK-004
- 2026-12-02 — D2 (approved) decomposed → TASK-004
- 2026-12-02 — D3 (approved) decomposed → TASK-004
- 2026-12-02 — D4 (approved) decomposed → TASK-005
- 2026-12-02 — D5 (approved) decomposed → TASK-004
- 2026-12-02 — D6 (approved) needs no task: it records what is left out
- 2026-12-02 — review: Gate A passed (all decisions built by TASK-004, TASK-005; D6 an exclusion; fidelity and spec landing confirmed, provenance derived), Gate B passed (both human test plans run on the owner's box), Gate C: FEATURE-001 signed off by František Bereň (owner) after review
