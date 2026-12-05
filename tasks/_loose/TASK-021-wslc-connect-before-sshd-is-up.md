---
id: TASK-021
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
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

- [x] `yolobox-wslc.ps1` prints `Ready:` and connects only after the SSH port has sent its `SSH-` greeting
- [x] When the greeting does not come in time, it warns with the log command instead of connecting
- [x] README (Compose and wslc connect sections) says the box takes a moment to start and what the `Connection aborted` error means

## Out of scope

- Making the entrypoint itself faster

## Human test plan

- [x] `.\yolobox-wslc.ps1 -Connect` on a fresh container → the SSH session opens without `Connection aborted`

## Outcome

`yolobox-wslc.ps1` now waits up to 180 s for the SSH port to send sshd's `SSH-` greeting, not merely to accept a connection, and prints `Waiting for SSH on port …` while it does. On timeout it warns with `wslc container logs <container>` and `-Connect` does not run `ssh`. The README's connect section explains the start-up delay and the `Connection aborted` error for Compose and wslc; the `launchers` spec has the new wait and a "Box still starting" scenario.
Verified headlessly: the check returns true for a running sshd, false for a listener that accepts and drops, false for a closed port; a real wslc recreate printed `Ready:` once sshd was up.
Human test plan passed on the owner's machine (2026-12-05): `.\yolobox-wslc.ps1 -Connect` on a fresh container waited, printed `Ready:` and opened the SSH session with no `Connection aborted`.
Seen in passing: on that start (and one on 2026-12-04) the fresh wslc box could not reach github.com, so the lifecycle skills were not updated; the box warned as designed. Not this task's scope.

## Implementation plan

_Drafted 2026-12-05 at pick._

1. `yolobox-wslc.ps1`: replace the port-open check with `Test-SshGreeting` (connect, read up to 64 bytes with a 2 s timeout, ready only when they start `SSH-`), polled for up to 180 s. On timeout warn with `wslc container logs <container>`; `-Connect` then does not run `ssh`.
2. README § Connect via SSH: the box needs a moment after start, what `Connection aborted` means, `docker compose logs -f`, and that `-Connect` waits. Changelog.
3. Spec `launchers`: the wait and the no-connect case.
4. Verify: the check against a running sshd, a listener that accepts and drops, a closed port; a real wslc recreate.
