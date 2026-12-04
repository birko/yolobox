---
id: TASK-008
parent: EPIC-002
feature: FEATURE-002
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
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

- [x] In a box built with the option, `claude mcp list` shows both servers, connected after `browser-start`
- [x] An agent can open a page and fill a form via Playwright MCP while the noVNC view shows it
- [x] chrome-devtools-mcp reports console messages and a performance trace for the same page
- [x] Without the option nothing is registered

## Out of scope

- pi MCP support beyond a README note

## Human test plan

- [x] `browser-start`, open the noVNC view, ask Claude in the box to fill a test form → watch the fields fill live; click into a field yourself mid-run and type → the agent sees the change
- [x] Ask Claude for the console errors and a performance summary of a page → it uses chrome-devtools-mcp

## Outcome

With `INSTALL_BROWSER=true` the image carries Playwright MCP 0.0.86 and Chrome DevTools MCP 1.13.0 (build args `PLAYWRIGHT_MCP_VERSION`, `CHROME_DEVTOOLS_MCP_VERSION`; +38 MB) and `browser-mcp`, a stdio relay that attaches either server to `http://127.0.0.1:9222` and runs `browser-start` on the first `tools/call`, so agent sessions that never use the browser cost no browser memory. Chrome DevTools MCP runs with usage statistics and CrUX lookups off. The entrypoint registers both servers in `~/.claude.json` and `~/.pi/agent/mcp.json` (pi supports MCP, so it got them too, beyond the README note in scope) and links the `box-browser` skill for both; a box without the stack removes only those entries and links. `browser-start` now takes a lock, so two servers asking at once start one browser.
Tests: `tests/browser-mcp.bats` (5, in CI's `browser-build` job); `browser-stack.bats` checks that a default box registers and links nothing and keeps a user's own MCP entry.
Human test plan passed on the owner's box (2026-12-04): both servers connected in `/mcp`; Claude filled httpbin's form while noVNC showed it, stopped when the owner took over and read back the owner's edit; console, network and a performance trace came from Chrome DevTools MCP on the same page. The run showed the skill let Claude give the watch line only after working; the skill now has it end its turn after the watch line, retested and passing.

## Implementation plan

_Drafted 2026-12-03 at pick. The owner chose "auto-start + tell the agent". Checked first: pi supports MCP (`pi mcp add`, `~/.pi/agent/mcp.json`); both servers start and list their tools without a browser and connect on the first tool call; an idle browser stack costs ~470 MB (PSS). Claude Code starts MCP servers with every session, so starting the browser at server start would hold that memory in every session — against D4. Hence the browser starts on the first **tool call** instead._

1. `Dockerfile` (with `INSTALL_BROWSER`): `npm install -g @playwright/mcp@0.0.86 chrome-devtools-mcp@1.13.0` (versions as build args `PLAYWRIGHT_MCP_VERSION`, `CHROME_DEVTOOLS_MCP_VERSION`; the newest releases at least two weeks old), npm cache cleaned.
2. `browser-mcp <playwright|devtools>` (Python, installed like `browser-start`): runs the server attached to `http://127.0.0.1:9222` (`--cdp-endpoint` / `--browserUrl`) and relays stdio; on the first `tools/call` it runs `browser-start` (its output to stderr, never into the protocol stream) before forwarding. `browser-start` takes a lock, so two servers asking at once start one browser.
3. Registration at container start, only with `INSTALL_BROWSER=true`: Claude Code user scope in `~/.claude.json` (`mcpServers.playwright`, `mcpServers.chrome-devtools`, command `browser-mcp`), pi via `pi mcp add` into `~/.pi/agent/mcp.json`. Without the option, those two entries are removed if a browser image registered them earlier; nothing else in either file is touched.
4. Skill `box-browser` (in the image at `/opt/yolobox/skills/box-browser`, linked into `~/.claude/skills` and `~/.pi/agent/skills` at start with the option, unlinked without): the browser tools exist, the browser starts on first use, give the user the `ssh -L 6080:localhost:6080` line and noVNC URL so they can watch, wait for them when they take over, `browser-stop` frees the memory.
5. Tests (browser image, `browser-mcp.bats`): registrations present; after `initialize`/`tools/list` no browser runs; a `tools/call` to Playwright's `browser_navigate` starts it and returns the page; chrome-devtools-mcp lists the same page; the skill is linked. Default image: no `browser-mcp`, no registration, no skill link.
6. README, changelog, spec `box-startup`, size in `docs/image-size.md`.
