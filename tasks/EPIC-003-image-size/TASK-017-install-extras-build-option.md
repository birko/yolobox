---
id: TASK-017
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P3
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

# INSTALL_EXTRAS build option

## Context

FEATURE-003 D5. Move `mc`, `expect`, `sshpass`, `screen` and `libxml2-utils` into a separate apt step gated by a new build argument `INSTALL_EXTRAS`, default `true` (nobody's box changes), off printing `Skipping extra tools`. Record the size with it off.

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [x] Default build still has all five tools
- [x] `INSTALL_EXTRAS=false` builds without them, smaller by the recorded amount
- [x] Passed by Compose and wslc, documented; `docs/specs/box-image.md` regenerated

## Out of scope

- Removing any tool for everyone

## Human test plan

- [x] Build with `INSTALL_EXTRAS=false` → `mc` not found; default → present

## Implementation plan

_Drafted 2026-12-06 at pick._

Model: `INSTALL_DOTNET` (TASK-015). Nothing in the image or its scripts uses the five tools (checked by grep).

1. `Dockerfile`: `ARG INSTALL_EXTRAS=true`; remove `mc expect sshpass screen libxml2-utils` from the toolset step; a new apt step (`--no-install-recommends`, as TASK-016) installs them only when it is `true`, otherwise prints `Skipping extra tools (INSTALL_EXTRAS=…)`; `ENV INSTALL_EXTRAS` beside the other flags.
2. `docker-compose.yml`, `yolobox-wslc.ps1`, `.env.example`, `.env.wsl.example`, README (features, build arguments, changelog).
3. Tests: `tests/extras.bats` (flag recorded; tools present with it on, absent with it off); drop the five from `tests/box-tools.bats`.
4. Build with `INSTALL_EXTRAS=false`, run the suite against both images, record the size; `/specs regen` box-image.

## Outcome

_Closed 2026-12-06._

- `Dockerfile`: `ARG INSTALL_EXTRAS=true`; `mc expect sshpass screen libxml2-utils` moved from the toolset step to their own apt step (`--no-install-recommends`), off prints `Skipping extra tools (INSTALL_EXTRAS=…)`; `ENV INSTALL_EXTRAS` records the choice. Passed by `docker-compose.yml` and `yolobox-wslc.ps1`; in both `.env` examples; README (features, build arguments, changelog).
- Size: default 2.42 GB (+1 MB for the separate step); with `INSTALL_EXTRAS=false` **2.39 GB**: the extras step is 57.9 MB, the image 28 MB smaller by `docker image inspect`. `docs/image-size.md`.
- Automated: `tests/extras.bats` (3 tests, adapts to the image); the five tools moved out of `tests/box-tools.bats`. Full suite 54/54 against the default and the `INSTALL_EXTRAS=false` image.
- Human test run by the user: `mc --version` → `command not found` without the option, Midnight Commander 4.8.30 by default.
- Spec: `docs/specs/box-image.md` regenerated; diff intended (D5): the five tools leave the toolset requirement, a new optional requirement with two scenarios.
- Review: build-flag gating on the `INSTALL_DOTNET` pattern; no security surface.
