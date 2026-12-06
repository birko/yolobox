---
id: TASK-016
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: in-progress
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

# Install system packages without recommends

## Context

FEATURE-003 D4. Use `apt-get install --no-install-recommends` in every apt step and drop `software-properties-common`, which nothing uses. That package is today the only thing that brings in Python, and `deepseek_override` is a Python 3 script, so install `python3` explicitly. Check that every tool the box documents still works (SSH, git over HTTPS, curl with certificates, tmux, vim, jq, gettext's `envsubst`). Record the saving.

Changes what the box contains for everyone: built on this fork; offered to krivulcik/yolobox only after the maintainer agrees (FEATURE-003 D4).

## Acceptance criteria

- [ ] All apt installs use `--no-install-recommends`; `software-properties-common` is gone; `python3` is installed explicitly
- [ ] `deepseek_override` runs; git clone over HTTPS, `curl https://…`, ssh login, tmux and `envsubst` work
- [ ] Size before/after recorded; `docs/specs/box-image.md` regenerated

## Out of scope

- Offering it upstream (needs the maintainer's agreement)

## Human test plan

- [ ] In the built box: `deepseek_override` with no arguments (usage printed), `git clone https://github.com/birko/yolobox /tmp/x`, `curl -sI https://github.com`, start tmux

## Implementation plan

_Drafted 2026-12-06 at pick._

Before: default image 2.62 GB; toolset apt layer 371 MB, .NET layer 647 MB.

1. `Dockerfile`, toolset step: `--no-install-recommends`; remove `software-properties-common`; add `python3`. The browser step already uses it; Playwright's `install --with-deps` runs its own apt and is left alone.
2. `Dockerfile`, .NET step: `--no-install-recommends` too (it is an apt install); check `dotnet --version` still works.
3. `tests/box-tools.bats`: as the box user, `python3` and `deepseek_override --help`; `git clone` over HTTPS and `curl https://` (certificates); `ssh -V`, `tmux -V`, `vim --version`, `jq`, `envsubst`; `software-properties-common` not installed. Network tests need the build machine's internet, like the build itself.
4. Rebuild, full suite, measure layers and total; `docs/image-size.md`, README changelog, `/specs regen` box-image.
