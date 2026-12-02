---
id: TASK-007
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
depends-on: [TASK-006]
blocks: [TASK-008, TASK-009]
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# browser-start and browser-stop commands

## Context

FEATURE-002 D4, D5. Two commands on the PATH, present only when the image was built with `INSTALL_BROWSER=true`:

- `browser-start` — starts Xvfb on a display, the VNC server on that display, noVNC/websockify on **127.0.0.1:6080**, and Chromium on that display with a dedicated profile under `/workspace/.home/browser-profile` and the DevTools protocol on **127.0.0.1:9222**. Idempotent: a second call reports it is already running. Prints how to view it (`ssh -L 6080:localhost:6080 …` then `http://localhost:6080`).
- `browser-stop` — stops all of them.

Every listener binds to 127.0.0.1 only; no port is published by Compose or wslc (D5). Nothing starts at container start (D4).

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [ ] `browser-start` brings up the display, VNC, noVNC on 127.0.0.1:6080 and Chromium with CDP on 127.0.0.1:9222, and prints the viewing instructions
- [ ] Calling it twice does not start a second set
- [ ] `browser-stop` leaves no browser, VNC or display process running
- [ ] No listener binds to 0.0.0.0; no new published port in `docker-compose.yml` or `yolobox-wslc.ps1`
- [ ] Browser profile persists in `/workspace/.home` across recreates

## Out of scope

- Launcher `-L` convenience (separate task)
- MCP configuration

## Human test plan

- [ ] In the box: `browser-start`; from the PC: `ssh -p 22222 -L 6080:localhost:6080 yolo@localhost`, open `http://localhost:6080` → Chromium visible and clickable
- [ ] `curl -s http://127.0.0.1:9222/json/version` in the box returns the browser version
- [ ] `ss -ltnp` in the box shows 6080 and 9222 on 127.0.0.1 only
- [ ] `browser-stop` → the noVNC page disconnects

## Implementation plan

_Populated by `/tasks plan TASK-007` — leave empty until then._
