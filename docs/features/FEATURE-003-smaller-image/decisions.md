---
id: FEATURE-003
created: 2026-12-02
---

# A smaller box image — Decisions

> The decision ledger for stakeholders. Every idea-branch is a row with exactly one **state**. Rows are never deleted — `removed` is a state, not a deletion — so the ledger stays auditable.

## Decisions

| ID | Decision | State | Rationale | Date | By | → Tasks |
|----|----------|-------|-----------|------|----|---------|
| D1 | Measure the image layer by layer before changing anything, and record the before/after size of every change | approved | The savings so far are estimates; measuring first shows which changes are worth doing | 2026-12-02 | František Bereň (owner) | TASK-010 |
| D2 | Remove waste that changes nothing the box can do: build-only tools left behind by the web-search extension, download caches, and sending unneeded files (such as the git history or a local settings file) to the build | changed | Measured about 250 MB together (caches 218 MB, build leftovers 31 MB); no user-visible change, so it can be offered to the original project directly. Changed: the item "files stored twice by ownership changes" was dropped, because measuring found it saves about 0.3 MB | 2026-12-02 | František Bereň (owner) | TASK-011, TASK-012 (cancelled), TASK-013, TASK-014, TASK-024 |
| D3 | The .NET SDK becomes an on/off option when building the box, on by default | approved | About 700 MB saved for boxes that turn it off; on by default so nobody's box changes unless they choose | 2026-12-02 | František Bereň (owner) | TASK-015 |
| D4 | Install system packages without their optional extras, drop one unused helper package, and install Python on purpose for the DeepSeek tuning command; built on this fork, offered upstream only after the maintainer agrees | approved | Estimated 100–200 MB, but it changes what the box contains for everyone; prepared and measured on this fork, offered upstream only after the maintainer agrees. Caution: the box's DeepSeek tuning command needs Python, which today arrives only through that helper package, so Python must then be installed on purpose | 2026-12-02 | František Bereň (owner) | TASK-016 |
| D5 | Rarely used tools (a file manager, scripting and SSH helpers, an older terminal multiplexer, an XML tool) become an on/off option, on by default | approved | Small saving (20–50 MB); low priority; nobody's box changes unless they choose | 2026-12-02 | František Bereň (owner) | TASK-017 |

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
- 2026-12-02 — D4 reworded before approval: Python is installed on purpose, since the DeepSeek tuning command needs it and it arrived only through the dropped helper package
- 2026-12-02 — D1 (approved) decomposed → TASK-010
- 2026-12-02 — D2 (approved) decomposed → TASK-011, TASK-012, TASK-013, TASK-014
- 2026-12-02 — D3 (approved) decomposed → TASK-015
- 2026-12-02 — D4 (approved) decomposed → TASK-016
- 2026-12-02 — D5 (approved) decomposed → TASK-017
- 2026-12-02 — D2 approved → changed: ownership-duplication item dropped after TASK-010 measured ~0.3 MB; TASK-012 cancelled (per František Bereň (owner))
- 2026-12-28 — review Gate A: every task merged (TASK-012 cancelled); the behaviour landed in the box-image spec.
- 2026-12-28 — review Gate B: TASK-013, TASK-015, TASK-016 and TASK-017 manual checks passed (run by František Bereň (owner), 2026-12-05 to 2026-12-06); TASK-010 N/A (a measurement). TASK-011 and TASK-014 claimed N/A with no test behind them; TASK-024 added `tests/image-size.bats` for both (merged, PR 24), so their N/A now holds.
- 2026-12-28 — FEATURE-003 signed off by František Bereň (owner) after review. Offering the savings to krivulcik/yolobox is filed as TASK-025.
