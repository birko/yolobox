---
id: TASK-006
parent: EPIC-002
feature: FEATURE-002
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: [TASK-007]
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# Optional browser stack in the image

## Context

FEATURE-002 D1, D3. New build argument `INSTALL_BROWSER` (default `false`, repo convention: off prints `Skipping …`). When `true` the image gets a Chromium usable headed on a virtual display, Xvfb, a VNC server for that display (e.g. x11vnc) and noVNC + websockify, plus the fonts needed to render pages.

Implementation point to settle in the plan: Ubuntu 24.04's `chromium` package is a snap shim that does not work in a container; candidates are Playwright's bundled Chromium (`npx playwright install --with-deps chromium`, matches Playwright MCP) or Google Chrome's .deb (amd64 only). Measure the added size and record it (FEATURE-003 measures).

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [ ] `INSTALL_BROWSER=false` (default) → image identical in content to today; build log shows `Skipping browser`
- [ ] `INSTALL_BROWSER=true` → Chromium, Xvfb, the VNC server and noVNC are installed and runnable by the container user
- [ ] Size added by the option is recorded in the README
- [ ] Build argument passed by Compose and wslc and documented; `docs/specs/box-image.md` regenerated

## Out of scope

- Starting/stopping the stack (next task)
- MCP wiring

## Human test plan

- [ ] Build with `INSTALL_BROWSER=true`, ssh in → `chromium --version` (or the chosen binary) and `Xvfb -help` work
- [ ] Build with defaults → none of them is present

## Implementation plan

_Populated by `/tasks plan TASK-006` — leave empty until then._
