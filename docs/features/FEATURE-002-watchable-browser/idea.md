---
id: FEATURE-002
created: 2026-12-02
owner: František Bereň
# status — one of: idea, review (built, sign-off pending), done, dropped, superseded
status: idea
# superseded-by: <FEATURE-NNN> — written by /feature decide when it supersedes this feature; absent otherwise
---

# A browser you can watch and take over

> Stakeholder-readable. A project manager or end user should understand the problem and the proposed shape without reading any code.

## Problem

Agents in the box cannot use a real browser that the user can see. Tasks such as filling in forms,
checking how a page looks, or comparing two designs need a browser the agent drives while the user
watches — and can step in, for example to log in or correct an input. Using the browser on the
user's own PC would break the sandbox the box exists to provide.

## Proposed shape

An optional browser inside the box. When switched on at build time, the box contains a browser
running on a virtual screen, plus a web page that shows that screen. The user starts it with one
command when needed. From their PC — whether the box runs locally or on a remote server — they
open the screen through their normal SSH connection and can watch or take over at any time. The
agents drive the same browser through two browser tools: one for clicking through flows and
filling forms, one for inspecting errors, network traffic and page speed.

## Open questions distilled from the grill

| id | question | type | blocked-by | state | claimed-by |
|----|----------|------|------------|-------|------------|
| Q1 | Does the browser run inside the box or on the user's PC? | decision | — | resolved → D1 | — |
| Q2 | Which browser tool do the agents use to drive it? | decision | Q1 | resolved → D2 | — |
| Q3 | Should the browser be in every box, or optional? | decision | — | resolved → D3 | — |
| Q4 | Does the browser run all the time or only when asked for? | decision | Q3 | resolved → D4 | — |
| Q5 | How does the user reach the browser screen, including when the box runs on a remote server? | decision | Q1 | resolved → D5 | — |
| Q6 | What if the in-box browser is not enough? | decision | Q1 | resolved → D6 | — |

The grill resolved every question it raised — see decisions.md.

**Fog** — concerns not yet precise enough to state as a question:

- How the user's logins in the box browser are kept or cleared between sessions.

## Out of scope (initial)

- Driving the browser on the user's own PC (kept only as a fallback, D6).

## Prototype

_Record the prototype decision explicitly — never leave it blank (see SKILL.md)._
- **Built** → link the `prototype.html` / `.md` / `prototype-states.html` / spike. **Built, then deleted** → which decisions it answered and the last commit that held it. **Skipped** → give the reason
  (e.g. "headless logic — the test suite is the proof"). **Pending/N/A** for stubs or superseded.
- Lean toward actually building one for pure look/UX features, and a state-model playground when the feature adds or changes states; lean toward skipping for other headless logic.

Pending
