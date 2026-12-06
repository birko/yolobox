---
id: TASK-015
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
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

# INSTALL_DOTNET build option

## Context

FEATURE-003 D3. Gate the .NET 10 SDK install behind a new build argument `INSTALL_DOTNET`, default `true` (nobody's box changes), off printing `Skipping .NET SDK`. The `DOTNET_ROOT`/`PATH` environment lines may stay; nothing else in the image depends on .NET. Record the size with it off.

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [x] Default build still has `dotnet --version` 10.x
- [x] `INSTALL_DOTNET=false` builds without the SDK and the image is smaller by the recorded amount
- [x] Passed by Compose and wslc, documented; `docs/specs/box-image.md` regenerated

## Out of scope

- Changing the default

## Human test plan

- [x] Build with `INSTALL_DOTNET=false` → `dotnet` not found in the box; with default → present

## Implementation plan

_Drafted 2026-12-06 at pick._

Model: `INSTALL_BROWSER` (gated `RUN`, the flag recorded with `ENV` so tests adapt to the image).

1. `Dockerfile`: `ARG INSTALL_DOTNET=true`; the Microsoft repo + `dotnet-sdk-10.0` step runs only when it is `true`, otherwise prints `Skipping .NET SDK (INSTALL_DOTNET=…)`; `ENV INSTALL_DOTNET=${INSTALL_DOTNET}` beside `ENV INSTALL_BROWSER`. `DOTNET_ROOT`/`PATH` stay.
2. `docker-compose.yml` (`INSTALL_DOTNET: ${INSTALL_DOTNET:-true}`), `yolobox-wslc.ps1` (`--build-arg INSTALL_DOTNET=…`, default `true`), `.env.example`, `.env.wsl.example`.
3. `tests/dotnet.bats`: the image records the flag; with it on, the box user's `dotnet --version` is 10.x; with it off, no `dotnet` and no `/usr/share/dotnet` or `/usr/lib/dotnet`.
4. Build with `INSTALL_DOTNET=false`, run the suite against both images, record the size difference in `docs/image-size.md`.
5. README (tools list, build options, changelog); `/specs regen` box-image.

## Outcome

_Closed 2026-12-06._

- `Dockerfile`: `ARG INSTALL_DOTNET=true`; the Microsoft repo + `dotnet-sdk-10.0` step is gated, off prints `Skipping .NET SDK (INSTALL_DOTNET=…)`; `ENV INSTALL_DOTNET` records the choice. Passed by `docker-compose.yml` and `yolobox-wslc.ps1`; in both `.env` examples; README (features, build arguments, changelog).
- Size: default 2.62 GB, unchanged; with `INSTALL_DOTNET=false` **1.74 GB** (.NET layer 647 MB; 879 MB by `docker image inspect`). Recorded in `docs/image-size.md`.
- Automated: `tests/dotnet.bats` (3 tests, adapts to the image). Full suite 47/47 against the default image and against an `INSTALL_DOTNET=false` image, so nothing else depends on .NET.
- Human test run by the user: `dotnet --version` as the box user → `command not found` in the `INSTALL_DOTNET=false` image, `10.0.115` in the default one.
- Spec: `docs/specs/box-image.md` regenerated; the diff (.NET moved from unconditional to a new optional requirement with two scenarios) is intended, D3.
- Review: build-flag gating on the established `INSTALL_BROWSER` pattern; no security surface (no new dependency, input, secret or endpoint).
