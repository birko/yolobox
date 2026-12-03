---
id: TASK-007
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

- [x] `browser-start` brings up the display, VNC, noVNC on 127.0.0.1:6080 and Chromium with CDP on 127.0.0.1:9222, and prints the viewing instructions
- [x] Calling it twice does not start a second set
- [x] `browser-stop` leaves no browser, VNC or display process running
- [x] No listener binds to 0.0.0.0; no new published port in `docker-compose.yml` or `yolobox-wslc.ps1`
- [x] Browser profile persists in `/workspace/.home` across recreates

## Out of scope

- A box start took ~35 min after a rebuild because the ~/.pi refresh copies 232 MB of extensions into a Windows workspace → deferred to TASK-018 (found while running this task's human test plan; it blocks that test on the owner's box)
- Launcher `-L` convenience (separate task)
- MCP configuration

## Human test plan

- [x] In the box: `browser-start`; from the PC: `ssh -p 22222 -L 6080:localhost:6080 yolo@localhost`, open `http://localhost:6080` → Chromium visible and clickable
  - **Passed 2026-12-03** (owner, Compose box on TASK-018's fast start): through the `ssh -L` tunnel, `http://localhost:6080/vnc.html` showed Chromium; the owner opened a site, clicked and typed in it.
- [x] `curl -s http://127.0.0.1:9222/json/version` in the box returns the browser version
  - **Passed 2026-12-03** (same session): `"Browser": "Chrome/159.0.8154.6"`.
- [x] `ss -ltnp` in the box shows 6080 and 9222 on 127.0.0.1 only
  - **Passed 2026-12-03** (same session; the image has no `ss`, so `/proc/net/tcp` was read): `0100007F:17C0` (6080), `0100007F:2406` (9222), `0100007F:170C` (5900); the only other listeners were sshd (`00000000:0016`) and Docker's embedded DNS (`127.0.0.11`).
- [x] `browser-stop` → the noVNC page disconnects
  - **Passed 2026-12-03** (same session): `browser-stop: stopped`, and the noVNC tab showed the connection lost.

## Outcome

`browser-start` / `browser-stop` (installed only with `INSTALL_BROWSER=true`): Xvfb `:99`, x11vnc on `127.0.0.1:5900`, noVNC on `127.0.0.1:6080`, Chromium (`--no-sandbox`) with DevTools on `127.0.0.1:9222` and its profile in `/workspace/.home/browser-profile`; waits for each, prints the `ssh -L` line and URL; a second start reports `already running`; stop ends all four. No port is published by Compose or wslc.
Tests: `tests/browser-run.bats` (5, a real box via `docker exec` after sshd takes over); `browser-stack.bats` also checks the commands are absent by default. CI gains a `browser-build` job (browser image + both browser test files). Human test plan passed on the owner's box.
Found while testing and filed: TASK-018 (box start copied 230 MB of pi extensions into the Windows workspace, ~35 min), fixed and merged before this closed.

## Implementation plan

_Drafted 2026-12-03 at pick (plan default; no grill — D4/D5 settle the behaviour)._

1. `browser-start` / `browser-stop` (sources in `home/yolo/.local/bin/`, installed to `/usr/local/bin` only when `INSTALL_BROWSER=true`). Run as the box user (re-exec through `su` when started as root).
   - start: Xvfb on `:99` (`-nolisten tcp`), x11vnc on it (`-localhost`, port 5900, no password: reachable only inside the box), websockify serving noVNC on `127.0.0.1:6080`, Chromium on the display with `--no-sandbox` (needed in the container, TASK-006), DevTools protocol on `127.0.0.1:9222`, profile `/workspace/.home/browser-profile` (stale `Singleton*` locks from a dead container removed first). Waits for each piece to answer, then prints the `ssh -L` line and the noVNC URL. Already running → says so and prints the same. State and logs in `/tmp/yolobox-browser/`.
   - stop: ends them in reverse order; nothing running → says so.
2. Test `tests/browser-run.bats` (skips unless the image has the browser stack): start → noVNC page and `/json/version` answer; listeners on 6080/9222/5900 bound to 127.0.0.1 only (`/proc/net/tcp`); a second start does not start a second set; stop → no process, nothing listening; profile in `/workspace/.home`.
3. CI: a second job builds with `INSTALL_BROWSER=true` and runs `browser-stack.bats` and `browser-run.bats`.
4. README (how to start, view locally and through a remote server, stop), changelog, spec, tests/README.
