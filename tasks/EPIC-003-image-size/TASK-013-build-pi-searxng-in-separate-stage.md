---
id: TASK-013
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: [TASK-010]
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# Build pi-searxng in a separate build stage

## Context

FEATURE-003 D2 (part). pi-searxng is cloned, `npm install`ed (dev dependencies included) and built with `tsc` inside the final image, so TypeScript and the dev dependencies stay in it. Build it in a separate stage and copy only `dist/`, `package.json` and production `node_modules` into the final image, owned by the user. Keep `PI_SEARXNG_REPO/REF` and the `INSTALL_PI` gate. Record the saving.

Upstream-neutral: offer back.

## Acceptance criteria

- [ ] The final image has pi-searxng's `dist/index.js` and its runtime dependencies, without TypeScript or dev dependencies
- [ ] `web_search` and `web_fetch` work in pi as before
- [ ] `INSTALL_PI=false` still skips it
- [ ] Size before/after recorded

## Out of scope

- pi-subagents (no build step)

## Human test plan

- [ ] In a built box with `SEARXNG_URL` set: pi `web_fetch` on a known page returns Markdown; `web_search` returns results

## Implementation plan

_Populated by `/tasks plan TASK-013` — leave empty until then._
