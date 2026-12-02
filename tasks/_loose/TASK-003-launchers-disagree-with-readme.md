---
id: TASK-003
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [SH-003]
pr: null
github-issue: null
jira-key: null
---

# Compose and WSL launchers disagree with each other and the README

## Context

Found by the first `/specs regen --all` (2026-12-02), specced as-is in `docs/specs/launchers.md`.
Three mismatches, plus a fourth found in use on 2026-12-02:

1. **App port.** `README.md` § *Exposed Ports* says port 3000 is published on host `4300` with Docker
   Compose. `docker-compose.yml` publishes only `${HOST_PORT:-22222}:22`. `yolobox-wslc.ps1` does
   publish `${AppPort}:3000` (default 4444).
2. **PI_* build args.** `README.md` (WSL section) says wslc passes the same build args as Compose,
   "including … the `PI_*` build args", and `yolobox-wslc.ps1` passes `PI_SUBAGENTS_REPO/REF` and
   `PI_SEARXNG_REPO/REF` when set. `docker-compose.yml` passes none of them, so with Compose the
   README's documented way to point at a fork (`--build-arg PI_SUBAGENTS_REPO=…`) works only with a
   plain `docker build`.
3. **Host UID/GID at build.** `docker-compose.yml` passes `USER_UID` / `USER_GID` from
   `HOST_UID` / `HOST_GID`; `yolobox-wslc.ps1` does not (the entrypoint remap still fixes this at
   runtime, so the effect is a slower first start, not broken ownership).
4. **Workspace hidden on Windows without `.env`.** `docker-compose.yml` defaults the mount to
   `${WORKSPACE_PATH:-${HOME}/workspace/${CONTAINER_NAME:-yolo-claudecode}}`. PowerShell has no
   `HOME`, so with no `.env` (or no `WORKSPACE_PATH` in it) the source becomes
   `/workspace/yolo-claudecode` — a path inside Docker Desktop's VM, invisible from Windows.
   Observed on the owner's box (`docker inspect` → `/workspace/yolo-claudecode -> /workspace`).
   The same `.env`-less start also has no `GITHUB_USERNAME`, so SSH refuses every key; the README's
   Quick Start does say to copy `.env.example`, but nothing warns when it was skipped.

Which side is right for (1) is a choice: either Compose gains `${APP_PORT:-4300}:3000`, or the
README stops claiming it. This is upstream's code, so the fix should be offered back
(AGENTS.md § Code structure: keep the fork upstreamable).

## Acceptance criteria

- [ ] README and `docker-compose.yml` agree on whether and where port 3000 is published
- [ ] `PI_SUBAGENTS_REPO/REF` and `PI_SEARXNG_REPO/REF` set in `.env` reach the build with Compose as they do with wslc; `.env.example` lists them
- [ ] `yolobox-wslc.ps1` passes `USER_UID` / `USER_GID` when `HOST_UID` / `HOST_GID` are set, and `.env.wsl.example` documents them
- [ ] On Windows, `docker compose up` without `WORKSPACE_PATH` does not mount a path inside Docker Desktop's VM: either the default resolves to the user's profile folder, or the README states plainly that `WORKSPACE_PATH` (and `GITHUB_USERNAME`) must be set on Windows
- [ ] `docs/specs/launchers.md` regenerated and its diff reviewed

## Out of scope

- `docker-compose.yml.template`, which is a fixed-value example
- `yolobox-redeploy.sh`, which builds nothing

## Human test plan

- [ ] Set `PI_SUBAGENTS_REF` to a tag in `.env`, run `docker compose build` → the build log shows the checkout of that ref
- [ ] `docker compose up -d` → `docker port yolo-claudecode` lists exactly what the README says

## Implementation plan

_Populated by `/tasks plan TASK-003` — leave empty until then._
