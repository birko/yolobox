---
id: FEATURE-002
created: 2026-12-02
---

# A browser you can watch and take over — Decisions

> The decision ledger for stakeholders. Every idea-branch is a row with exactly one **state**. Rows are never deleted — `removed` is a state, not a deletion — so the ledger stays auditable.

## Decisions

| ID | Decision | State | Rationale | Date | By | → Tasks |
|----|----------|-------|-----------|------|----|---------|
| D1 | The browser (Chromium) runs inside the box on a virtual screen, shown to the user through a web page (noVNC) | approved | Keeps the sandbox intact: the agent never touches the user's own browser, files or logins | 2026-12-02 | František Bereň (owner) | TASK-006 |
| D2 | Agents use two browser tools on one shared browser: Playwright for clicking through flows and filling forms, Chrome DevTools for errors, network traffic, page speed and slow-connection testing | approved | Each tool covers what the other is weak at; sharing one browser means the user watches a single window whichever tool is acting | 2026-12-02 | František Bereň (owner) | TASK-008 |
| D3 | The browser is an on/off option when the box is built, off by default | approved | It adds a few hundred MB; boxes that don't need it stay small, and the original project is unaffected | 2026-12-02 | František Bereň (owner) | TASK-006 |
| D4 | The browser starts with a command, or by itself when an agent first uses a browser tool, and stops with a command; it never runs all the time | changed | An idle box uses no memory for it; starting on first use spares the user a step, and an agent session that never uses the browser still costs nothing | 2026-12-03 | František Bereň (owner) | TASK-007, TASK-008 |
| D5 | The browser screen is reachable only through the user's SSH connection to the box, locally or on a remote server; the Windows launcher's connect option opens that path automatically, and the README shows the same for remote servers | approved | Whoever reaches the screen controls the browser and its logins; the SSH key already protects the box, and nothing new is exposed on the network | 2026-12-02 | František Bereň (owner) | TASK-007, TASK-009 |
| D6 | Fallback: let the agent drive a dedicated Chrome on the user's PC through a reverse SSH tunnel | deferred | Unblock condition: only if the in-box browser proves insufficient for a real task | 2026-12-02 | František Bereň (owner) | — |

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
- 2026-12-02 — D6 proposed → deferred (per František Bereň (owner))
- 2026-12-02 — D1 (approved) decomposed → TASK-006
- 2026-12-02 — D2 (approved) decomposed → TASK-008
- 2026-12-02 — D3 (approved) decomposed → TASK-006
- 2026-12-02 — D4 (approved) decomposed → TASK-007
- 2026-12-02 — D5 (approved) decomposed → TASK-007, TASK-009
- 2026-12-03 — D3 note, no change of state: TASK-006 measured the browser stack at about 1 GB (990 MB layer), not the few hundred MB the rationale assumed; it stays off by default, so the decision holds
- 2026-12-03 — D4 approved → changed (per František Bereň (owner), chosen during TASK-008 as "auto-start + tell the agent"): the browser also starts by itself on an agent's first browser tool call; it still never runs all the time. Recorded at review on 2026-12-05.
- 2026-12-05 — review: Gate A passed (all approved and changed decisions built by TASK-006–009, all merged; D6 deferred; D4's change recorded and two new patterns added to the rulebook at review; spec landing confirmed in box-image, box-startup, launchers, provenance derived), Gate B passed (all four human test plans run by František Bereň (owner) on the owner's Compose box 2026-12-03/04 and with wslc 2026-12-04), Gate C: FEATURE-002 signed off by František Bereň (owner) after review
