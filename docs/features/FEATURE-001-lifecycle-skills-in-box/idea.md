---
id: FEATURE-001
created: 2026-12-02
owner: František Bereň
# status — one of: idea, review (built, sign-off pending), done, dropped, superseded
status: done
# superseded-by: <FEATURE-NNN> — written by /feature decide when it supersedes this feature; absent otherwise
---

# Lifecycle skills inside the box

> Stakeholder-readable. A project manager or end user should understand the problem and the proposed shape without reading any code.

## Problem

The agents running inside a yolobox (Claude Code and pi) do not have the team's project-lifecycle
skills — the feature, task, spec and review workflow used on the host. Work done inside the box
therefore cannot follow the same process, and copying the skills in by hand is easy to forget and
goes stale.

## Proposed shape

When a box starts and the owner has switched the option on, it fetches the public
project-lifecycle-skills repository (first start: download it; later starts: update it) and runs
its two installers, so both Claude Code and pi see the skills. The download is kept in the box's
persistent area, so it survives a rebuild of the box. Where pi already ships its own skill with
the same name as a lifecycle skill, the lifecycle one is used. If the download or update fails,
the box still starts and tells the user how to retry with one command.

## Open questions distilled from the grill

| id | question | type | blocked-by | state | claimed-by |
|----|----------|------|------------|-------|------------|
| Q1 | Should installing the skills be an on/off option, and what is the default? | decision | — | resolved → D1 | — |
| Q2 | Can the repository be fetched without credentials? | research | — | resolved — yes, it is public | — |
| Q3 | Do the installed skills survive a box restart and a rebuild? | research | — | resolved → D3 | — |
| Q4 | Where pi already ships a skill with the same name (grill-me, tdd, code-review), which version wins? | decision | Q1 | resolved → D4 | — |
| Q5 | Where should the downloaded repository live inside the box? | decision | Q3 | resolved → D3 | — |
| Q6 | What happens when the download or update fails? | decision | — | resolved → D5 | — |
| Q7 | Are the Birko-specific skills included? | decision | — | resolved → D6 | — |

The grill resolved every question it raised — see decisions.md.

**Fog** — concerns not yet precise enough to state as a question:

- none

## Out of scope (initial)

- The Birko-specific skills, which live in a separate repository.
- Building the skills into the image itself (they are fetched when the box starts).

## Prototype

_Record the prototype decision explicitly — never leave it blank (see SKILL.md)._
- **Built** → link the `prototype.html` / `.md` / `prototype-states.html` / spike. **Built, then deleted** → which decisions it answered and the last commit that held it. **Skipped** → give the reason
  (e.g. "headless logic — the test suite is the proof"). **Pending/N/A** for stubs or superseded.
- Lean toward actually building one for pure look/UX features, and a state-model playground when the feature adds or changes states; lean toward skipping for other headless logic.

Pending
