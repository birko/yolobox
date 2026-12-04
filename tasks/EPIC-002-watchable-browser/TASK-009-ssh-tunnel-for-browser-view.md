---
id: TASK-009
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
pr: 13
github-issue: null
jira-key: null
---

# SSH tunnel to the browser view from launchers and README

## Context

FEATURE-002 D5. The browser view is reached only through the user's SSH connection: `ssh -L 6080:localhost:6080 …` from the PC, which works the same for a box on a remote server because SSH ends inside the box.

- `yolobox-wslc.ps1 -Connect` adds `-L <BROWSER_PORT>:localhost:6080` (host port default 6080, configurable via `BROWSER_PORT` in `.env.wsl` for side-by-side boxes) and the printed `Ready:` line shows it.
- README: a section for Compose/remote servers with the `ssh -L` line, a `~/.ssh/config` `LocalForward` example, and `-J` for a jump host.

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [x] `.\yolobox-wslc.ps1 -Connect` opens an SSH session that also forwards the browser view port
- [x] README documents local, remote-server and jump-host access, and that no port is published
- [x] Two boxes side by side can use different `BROWSER_PORT` values

## Out of scope

- Changing `yolobox-redeploy.sh` (it does not connect)

## Human test plan

- [x] `.\yolobox-wslc.ps1 -Connect`, run `browser-start` in the session → `http://localhost:6080` on the PC shows the browser
- [x] From another machine: `ssh -p <port> -L 6080:localhost:6080 yolo@<server>` → same result

## Outcome

`yolobox-wslc.ps1` takes `-BrowserPort` (else the `BROWSER_PORT` setting, else 6080). For a box configured with `INSTALL_BROWSER=true`, `-Connect` adds `-L <BrowserPort>:localhost:6080`, and the `Ready:` output shows that line and the noVNC URL; without the browser stack the output is unchanged. README: watching locally, on a remote server, through a jump host (`-J`), with a `LocalForward` in `~/.ssh/config`; ports 6080 and 9222 are never published (Exposed Ports too); `BROWSER_PORT` in the wslc table and `.env.wsl.example`. Not in `.env.example`: Compose opens no SSH session, so the setting has nothing to configure there (docs-rule exception).

Human test plan, 2026-12-04, on the owner's PC after `wsl --update` (WSL 3.0.5): `.\yolobox-wslc.ps1 -Build -Connect` with `INSTALL_BROWSER=true` and `BROWSER_PORT=6081` printed `ssh -p 33333 -L 6081:localhost:6080 yolo@localhost` and the 6081 noVNC URL; after `browser-start` the owner saw noVNC on `http://localhost:6081`, with their Compose box on 6080 beside it. The automatic login came too early (`Connection aborted`, filed as TASK-021) and the owner ran the printed `ssh` line by hand. Check 2 was not run from a second machine; the owner accepted the same `ssh -L` tunnel, proven on both Compose (TASK-008) and wslc, as covering it. Before the owner had `wslc`, a dry run against a stand-in `wslc` showed the same lines, and the script parses in PowerShell 7 and 5.1.

## Implementation plan

_Drafted 2026-12-04 at pick._

1. `yolobox-wslc.ps1`: `-BrowserPort` (default the `BROWSER_PORT` setting, else 6080). When the box is built with `INSTALL_BROWSER=true`, `-Connect` adds `-L <BrowserPort>:localhost:6080` and the `Ready:` line shows the tunnel and the noVNC URL; without the browser stack nothing changes.
2. `BROWSER_PORT` goes into `.env.wsl.example` and the README's wslc variable table. Not into `.env.example`: it is a setting of the launcher's SSH session, and Compose opens none (docs-rule exception, noted in the outcome).
3. README, Browser stack section: watching from your PC, from a box on a remote server, through a jump host (`-J`), and a `~/.ssh/config` `LocalForward` example; ports 6080 and 9222 are never published. Exposed Ports says the same. Dated changelog entry.
4. No automated test: CI has no `wslc`. The script is parse-checked, and the human test plan covers `-Connect`.
