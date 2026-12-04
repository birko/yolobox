---
id: TASK-019
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-03
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [FIELD-002]
pr: null
github-issue: null
jira-key: null
---

# SSH host key changes on every rebuild

## Context

Field report, 2026-12-03, on the owner's Compose box: after each image rebuild, `ssh -p 22222 yolo@localhost`
stopped with `WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!` and refused to connect until
`ssh-keygen -R "[localhost]:22222"` removed the old entry (three stale entries had piled up by then).

Mechanism: the SSH server's host keys (`/etc/ssh/ssh_host_*`) are generated when the `openssh-server`
package is installed in the `Dockerfile`'s apt step, so every image build gets new keys, and every box from
a rebuilt image presents a new identity. `yolobox-wslc.ps1` works around it by running `ssh-keygen -R`
after each start; the Compose path and `yolobox-redeploy.sh` do not. The workaround also trains people to
accept a changed host key, which is the warning that matters on a box running on a remote server.

Direction: keep the host keys with the box's persisted state, e.g. generate them on first start into
`/workspace/.home/.ssh-host-keys/` (or reuse them from there) and point `sshd` at them, so a box keeps its
identity across rebuilds and recreates, and a new workspace gets new keys. Keys must never be in the image
or the repo.

## Acceptance criteria

- [ ] A rebuilt image started on an existing workspace presents the same SSH host key as before
- [ ] A new workspace gets its own, newly generated host keys; the image itself carries none that are used
- [ ] Host private keys in the workspace are readable by root only
- [ ] `yolobox-wslc.ps1` no longer needs to remove the known_hosts entry on every start (keep it only where the key really changed, or drop it), and the README says when a host key changes
- [ ] Test: two starts from different builds on one workspace show the same host key fingerprint

## Out of scope

- Changing how users authenticate (keys from `GITHUB_USERNAME` stay as they are)

## Human test plan

- [ ] On the owner's box: connect once, rebuild the image, recreate → `ssh` connects without the host-key warning

## Implementation plan

_Populated by `/tasks plan TASK-019` — leave empty until then._
