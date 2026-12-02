---
id: TASK-003
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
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

- [x] README and `docker-compose.yml` agree on whether and where port 3000 is published
- [x] `PI_SUBAGENTS_REPO/REF` and `PI_SEARXNG_REPO/REF` set in `.env` reach the build with Compose as they do with wslc; `.env.example` lists them
- [x] `yolobox-wslc.ps1` passes `USER_UID` / `USER_GID` when `HOST_UID` / `HOST_GID` are set, and `.env.wsl.example` documents them
  - Verified by reading and a clean PowerShell parse only: `wslc` is not installed on the machine this was built on.
- [x] On Windows, `docker compose up` without `WORKSPACE_PATH` does not mount a path inside Docker Desktop's VM: either the default resolves to the user's profile folder, or the README states plainly that `WORKSPACE_PATH` (and `GITHUB_USERNAME`) must be set on Windows
- [x] `docs/specs/launchers.md` regenerated and its diff reviewed

## Out of scope

- `docker-compose.yml.template`, which is a fixed-value example
- `yolobox-redeploy.sh`, which builds nothing

## Human test plan

- [x] Set `PI_SUBAGENTS_REF` to a tag in `.env`, run `docker compose build` → the build log shows the checkout of that ref
  - **Passed 2026-12-02, run by the agent** (owner accepted agent runs): a throwaway Compose project `yolo-t003` from PowerShell, `--env-file` with `PI_SUBAGENTS_REF=07871e1…` (pi-subagents has no tags; its one commit stood in) → the build log ran `checkout '07871e1be9e2143b9ca4733474582fc9d6838eef'`.
- [x] `docker compose up -d` → `docker port yolo-claudecode` lists exactly what the README says
  - **Passed 2026-12-02, run by the agent** (same throwaway box, `HOST_PORT=22299`, `APP_PORT=4399`): `docker port` listed `22/tcp -> 22299` and `3000/tcp -> 4399`, as the README now says; with `HOME` unset the workspace was `C:\Users\FinStat/workspace/yolo-t003`. Box, network and folder removed afterwards.

## Outcome

`docker-compose.yml`: publishes `${APP_PORT:-4300}:3000`; passes `PI_SUBAGENTS_REPO/REF` and `PI_SEARXNG_REPO/REF` as valueless build args (taken from `.env` when set, otherwise the Dockerfile defaults apply — checked with `docker compose config`); workspace default falls back to `USERPROFILE` when `HOME` is unset. `yolobox-wslc.ps1`: `USER_UID` / `USER_GID` from `HOST_UID` / `HOST_GID`. `.env.example` (`APP_PORT`, `PI_*`, the Windows workspace default) and `.env.wsl.example` (`HOST_UID` / `HOST_GID`) updated. README: Compose variables table, a Windows note on `GITHUB_USERNAME`, changelog incl. that a Windows box started without `WORKSPACE_PATH` gets a new workspace folder and how to copy the old one (old path checked readable).
Spec `launchers` updated (two requirements, two scenarios). Verified on a real throwaway Compose box from PowerShell; the WSL launcher change by reading and parse only (no `wslc` here).

## Implementation plan

_Drafted 2026-12-02 at pick; the owner chose that Compose publishes port 3000 (matching the README and wslc)._

1. `docker-compose.yml`: publish `${APP_PORT:-4300}:3000`; pass `PI_SUBAGENTS_REPO/REF` and `PI_SEARXNG_REPO/REF` as build args with the Dockerfile's defaults; workspace default `${HOME:-${USERPROFILE}}/workspace/...` (Compose supports the nested default — checked with `docker compose config`: with `HOME` empty it resolves to the profile folder).
2. `yolobox-wslc.ps1`: pass `USER_UID` / `USER_GID` from `HOST_UID` / `HOST_GID` when set (build-arg support permitting).
3. `.env.example`: `APP_PORT`, the four `PI_*` build args; `.env.wsl.example`: `HOST_UID` / `HOST_GID`.
4. README: Compose variables table (`APP_PORT`, `WORKSPACE_PATH` default on Windows), a Windows note that `GITHUB_USERNAME` is needed for SSH, changelog incl. that a Windows box started without `WORKSPACE_PATH` now uses a new folder.
5. Verify with `docker compose config` (both HOME set and unset), a real `docker compose up` (port 3000 published, a `PI_SUBAGENTS_REF` from `.env` reaches the build log); `docs/specs/launchers.md` regen.
