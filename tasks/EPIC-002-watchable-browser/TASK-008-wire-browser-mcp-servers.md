---
id: TASK-008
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
depends-on: [TASK-007]
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# Wire Playwright MCP and chrome-devtools-mcp to the shared browser

## Context

FEATURE-002 D2. Agents drive the one Chromium that `browser-start` runs, through two MCP servers attached over CDP at `http://127.0.0.1:9222`:

- Playwright MCP (`@playwright/mcp`) with its CDP-endpoint option — flows and form filling.
- chrome-devtools-mcp with its browser-URL option — console, network, performance traces, throttling.

Register both for Claude Code at user scope when the image was built with `INSTALL_BROWSER=true` (installed in the image, registered by the entrypoint or a one-time step so the registration survives in the persisted `~/.claude.json`). If an agent calls them while the browser is not running, the failure message should point at `browser-start`. pi: check whether pi supports MCP; if not, note it in README and leave it out.

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [ ] In a box built with the option, `claude mcp list` shows both servers, connected after `browser-start`
- [ ] An agent can open a page and fill a form via Playwright MCP while the noVNC view shows it
- [ ] chrome-devtools-mcp reports console messages and a performance trace for the same page
- [ ] Without the option nothing is registered

## Out of scope

- pi MCP support beyond a README note

## Human test plan

- [ ] `browser-start`, open the noVNC view, ask Claude in the box to fill a test form → watch the fields fill live; click into a field yourself mid-run and type → the agent sees the change
- [ ] Ask Claude for the console errors and a performance summary of a page → it uses chrome-devtools-mcp

## Implementation plan

_Populated by `/tasks plan TASK-008` — leave empty until then._
