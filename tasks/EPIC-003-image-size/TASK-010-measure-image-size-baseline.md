---
id: TASK-010
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P1
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: [TASK-011, TASK-012, TASK-013, TASK-014, TASK-015, TASK-016, TASK-017]
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# Measure the image size baseline

## Context

FEATURE-003 D1. Before any slimming, build the image with default arguments and record the total size and the per-layer sizes from `docker history yoloimage` (and `docker image ls`), mapped to the Dockerfile step that made each layer. Record it in `docs/image-size.md` as the baseline table, with the commit, date and build arguments, and a section each later size task appends its before/after row to. Also record the size with `INSTALL_PI=false` so optional parts are visible.

The estimates in the FEATURE-003 decisions (.NET ~700 MB, chown duplication 100–300 MB, …) are unmeasured; this task replaces them with numbers.

## Acceptance criteria

- [x] `docs/image-size.md` holds the total and per-step sizes for default args and for `INSTALL_PI=false`, with commit and date
- [x] Each FEATURE-003 decision's estimate is confirmed or corrected in that file
- [x] The file has a before/after log section other tasks append to

## Out of scope

- Changing the Dockerfile

## Human test plan

N/A — a measurement; the recorded numbers are checked by rebuilding at the same commit

## Outcome

Measured 2026-12-02 at `1696e40` and written to `docs/image-size.md`. Default image 3.15 GB, `INSTALL_PI=false` 2.35 GB (pi costs 791 MB).
Estimates corrected: npm caches 218 MB (est. 50+), .NET 647 MB (est. 700+), apt slimming ~91 MiB (est. 100–200), extras ~25 MiB (in range),
pi-searxng dev deps ~31 MB (est. 50–100), chown duplication ~0.3 MB (est. 100–300 — the re-owning layers copy almost nothing),
.dockerignore: build context only 0.72 MB, so its value is keeping a local `.env` out, not speed. Not covered by any decision: the Claude Code binary, 398 MB.
Verified by reading `docker history`, `docker image inspect` and `du` inside the built image; the measurement images were removed afterwards.

## Implementation plan

_Drafted 2026-12-02 at pick (plan default; no grill — a measurement with no design choice)._

1. Build at the current commit with default build args, no cache: `docker build --no-cache -t yolosize:default .`
2. Build again with `--build-arg INSTALL_PI=false` as `yolosize:nopi` (separate tag, so neither touches the user's `yoloimage`).
3. For each: total from `docker image inspect -f '{{.Size}}'`, per-layer sizes from `docker history --no-trunc --format '{{.Size}}\t{{.CreatedBy}}'`, mapped to the Dockerfile step.
4. Measure the specific estimates directly where `docker history` cannot separate them:
   - .NET SDK: size of the .NET layer.
   - chown duplication: size of each layer whose step is a `chown -R` of already-present files.
   - pi-searxng build leftovers: `du` of its `node_modules` dev-only part and TypeScript inside the image.
   - npm caches: `du -sh /root/.npm /home/yolo/.npm` inside the image.
   - apt recommends: `apt-get install --no-install-recommends -s` vs default on the same package list, in a throwaway container from `ubuntu:24.04`.
   - optional tools: installed size of `mc expect sshpass screen libxml2-utils` (`dpkg-query -W -f '${Installed-Size}'`).
   - build context: size sent with and without `.git` etc.
5. Write `docs/image-size.md`: method, baseline table (default / `INSTALL_PI=false`), per-step table, an estimate-vs-measured table per FEATURE-003 decision, and an empty `## Change log` table (task, change, before, after, saving) for TASK-011..017.
6. Remove the `yolosize:*` images afterwards.
