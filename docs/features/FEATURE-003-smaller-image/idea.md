---
id: FEATURE-003
created: 2026-12-02
owner: František Bereň
# status — one of: idea, review (built, sign-off pending), done, dropped, superseded
status: done
# superseded-by: <FEATURE-NNN> — written by /feature decide when it supersedes this feature; absent otherwise
---

# A smaller box image

> Stakeholder-readable. A project manager or end user should understand the problem and the proposed shape without reading any code.

## Problem

The box image is large, so building it, downloading it and running several boxes side by side
costs time and disk space. Part of the size is waste (files stored twice, leftover build tools and
download caches) and part is software not every user needs.

## Proposed shape

Measure first, so every change has a known saving. Then remove the waste in ways that do not
change what the box can do, and make the large optional parts switchable — kept on by default so
existing users see no difference. Changes that would alter what the box contains for everyone
are prepared on this fork and offered to the original project only after its maintainer agrees.

## Open questions distilled from the grill

| id | question | type | blocked-by | state | claimed-by |
|----|----------|------|------------|-------|------------|
| Q1 | Where does the image's size actually come from? | research | — | resolved → D1 | — |
| Q2 | Which reductions change nothing about what the box can do? | research | Q1 | resolved → D2 | — |
| Q3 | Should the .NET SDK become optional, and with what default? | decision | — | resolved → D3 | — |
| Q4 | Should the system packages be installed without their optional extras? | decision | — | resolved → D4 | — |
| Q5 | Should rarely used tools become optional? | decision | — | resolved → D5 | — |

The grill resolved every question it raised — see decisions.md.

**Fog** — concerns not yet precise enough to state as a question:

- none

## Out of scope (initial)

- Switching to a different base system than Ubuntu 24.04.

## Prototype

_Record the prototype decision explicitly — never leave it blank (see SKILL.md)._
- **Built** → link the `prototype.html` / `.md` / `prototype-states.html` / spike. **Built, then deleted** → which decisions it answered and the last commit that held it. **Skipped** → give the reason
  (e.g. "headless logic — the test suite is the proof"). **Pending/N/A** for stubs or superseded.
- Lean toward actually building one for pure look/UX features, and a state-model playground when the feature adds or changes states; lean toward skipping for other headless logic.

Skipped — a change to how the image is built, with nothing to look at; the recorded measurements (docs/image-size.md) and the tests are the proof.
