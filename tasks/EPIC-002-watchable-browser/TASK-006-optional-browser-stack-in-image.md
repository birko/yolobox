---
id: TASK-006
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

- [x] `INSTALL_BROWSER=false` (default) → image identical in content to today; build log shows `Skipping browser`
  - No files added (the step is a 4.1 kB layer that only prints `Skipping browser stack`); the image does gain two environment variables, `INSTALL_BROWSER=false` and `PLAYWRIGHT_BROWSERS_PATH`.
- [x] `INSTALL_BROWSER=true` → Chromium, Xvfb, the VNC server and noVNC are installed and runnable by the container user
- [x] Size added by the option is recorded in the README
- [x] Build argument passed by Compose and wslc and documented; `docs/specs/box-image.md` regenerated

## Out of scope

- Starting/stopping the stack (next task)
- MCP wiring

## Human test plan

- [x] Build with `INSTALL_BROWSER=true`, ssh in → `chromium --version` (or the chosen binary) and `Xvfb -help` work
  - **Passed 2026-12-03, run by the agent** (owner accepted agent runs): image built with `INSTALL_BROWSER=true`; `tests/browser-stack.bats` as the box user: `chromium --version` (Google Chrome for Testing 159.0.8154.6), a headless page render, `Xvfb`, `x11vnc`, `websockify` and noVNC's `vnc.html` present. Also by hand: Xvfb on `:99` with a headed Chromium, whose DevTools endpoint on `127.0.0.1:9222` answered.
- [x] Build with defaults → none of them is present
  - **Passed 2026-12-03, run by the agent**: default build, same test file — none of `chromium`, `Xvfb`, `x11vnc`, `websockify` or `/opt/ms-playwright` present.

## Outcome

`Dockerfile`: build args `INSTALL_BROWSER` (default `false`) and `PLAYWRIGHT_VERSION` (default `1.65.1`); when on, `npx playwright install --with-deps --no-shell chromium` into `/opt/ms-playwright`, `/usr/local/bin/chromium` link, Xvfb, x11vnc, noVNC/websockify and fonts, apt lists and npm cache cleaned in the step; `ENV INSTALL_BROWSER` records the choice. Passed by Compose and `yolobox-wslc.ps1`, documented in both env templates, a README section and changelog.
Size: **+990 MB** by layer (Chromium 419 MB), image 2.86 → 4.23 GB; recorded in `docs/image-size.md` and the README. FEATURE-002 D3's rationale assumed a few hundred MB; noted in its History.
Test `tests/browser-stack.bats` (adapts to the image); suite 20/20 on the default build. CI tests the default build only, so the browser path is covered by local runs.
For TASK-007: inside the container Chromium needs `--no-sandbox`; headed Chromium on Xvfb with CDP on 9222 works.

## Implementation plan

_Drafted 2026-12-03 at pick; the owner chose Playwright's Chromium (Ubuntu's `chromium-browser` is a snap stub, checked)._

1. `Dockerfile`: build args `INSTALL_BROWSER` (default `false`) and `PLAYWRIGHT_VERSION` (default `1.65.1`, released 2026-11-13); `ENV PLAYWRIGHT_BROWSERS_PATH=/opt/ms-playwright` and `ENV INSTALL_BROWSER` so tools and tests can see the choice. When on, after Node.js: `npx playwright@<ver> install --with-deps --no-shell chromium` (headed only, no headless shell), apt `xvfb x11vnc novnc websockify` plus fonts, a stable `/usr/local/bin/chromium` link to the installed binary, apt lists and npm cache cleaned in the same step. Off → `Skipping browser stack`.
2. Compose (`INSTALL_BROWSER` with default, `PLAYWRIGHT_VERSION` valueless), `yolobox-wslc.ps1`, both env templates, README section + changelog.
3. Test `tests/browser-stack.bats`, adapting to the image: `INSTALL_BROWSER=false` → no browser, display or VNC binaries; `true` → each runs as the box user (`chromium --version`, a real headless page load, `Xvfb`, `x11vnc`, `websockify`, the noVNC page).
4. Measure the option's size (default build vs `INSTALL_BROWSER=true`) into `docs/image-size.md` and the README.
5. Spec `box-image` (requirement for the option).
