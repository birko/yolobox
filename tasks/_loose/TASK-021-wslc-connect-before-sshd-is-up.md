---
id: TASK-021
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-04
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [FIELD-004]
pr: null
github-issue: null
jira-key: null
---

# wslc -Connect logs in before sshd is up

## Context

Field report, 2026-12-04, on the owner's machine (first `wslc` run, while testing TASK-009):
`.\yolobox-wslc.ps1 -Build -Connect` printed `Ready:` and then `ssh` failed at once with
`kex_exchange_identification: read: Connection aborted`. The same error met the owner on the Compose box
earlier that day when connecting right after `docker compose up`.

Mechanism: the launcher's wait (up to 30 s) only checks that a TCP connection to the SSH port opens. The
runtime's port forwarding accepts that connection as soon as the container runs, while the entrypoint is
still working (pi refresh, lifecycle skills update; ~25 s on the owner's box) and `sshd` is not started
yet. So the wait passes immediately and the forwarded connection is dropped.

Direction: wait until the port answers with the SSH greeting (a line starting `SSH-`), with a longer limit
than 30 s because a first start can take longer, and say so when the limit is hit. Compose has no launcher
that waits; the README's connect section should say the box needs a moment after `up` and how to tell
(`docker compose logs` / the error above).

## Acceptance criteria

- [ ] `yolobox-wslc.ps1` prints `Ready:` and connects only after the SSH port has sent its `SSH-` greeting
- [ ] When the greeting does not come in time, it warns with the log command instead of connecting
- [ ] README (Compose and wslc connect sections) says the box takes a moment to start and what the `Connection aborted` error means

## Out of scope

- Making the entrypoint itself faster

## Human test plan

- [ ] `.\yolobox-wslc.ps1 -Connect` on a fresh container → the SSH session opens without `Connection aborted`

## Implementation plan

_Populated by `/tasks plan TASK-021` — leave empty until then._
