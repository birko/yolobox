---
id: TASK-019
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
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

- [x] A rebuilt image started on an existing workspace presents the same SSH host key as before
- [x] A new workspace gets its own, newly generated host keys; the image itself carries none that are used
- [x] Host private keys in the workspace are readable by root only
- [x] `yolobox-wslc.ps1` no longer needs to remove the known_hosts entry on every start (keep it only where the key really changed, or drop it), and the README says when a host key changes
- [x] Test: two starts from different builds on one workspace show the same host key fingerprint

## Out of scope

- Changing how users authenticate (keys from `GITHUB_USERNAME` stay as they are)

## Human test plan

- [x] On the owner's box: connect once, rebuild the image, recreate → `ssh` connects without the host-key warning

## Outcome

The image carries no SSH host keys. The entrypoint keeps them in `/workspace/.ssh-host-keys/` (root, 700; private keys 600), copies them into `/etc/ssh` on every start, generates only missing key types and copies the set back, so a box keeps its identity across rebuilds and recreates and a new workspace gets its own. Copying instead of pointing sshd at the workspace keeps sshd's permission check passing on mounts without Unix permissions. `yolobox-wslc.ps1` no longer deletes the `known_hosts` entry on every start. README: when the key changes (new workspace, once after this update) and what to do; SSH Security Notes; changelog. Specs `box-image`, `box-startup`, `launchers` updated.
Tests: `tests/ssh-host-keys.bats` (6), full suite 39/39 locally.
Security pass: the change moves host keys out of the image (where everyone with the image shared them) into the box's own workspace, root-only inside the box. The box user has passwordless sudo and the host user can read the workspace, so root-only is defence in depth, not a boundary; README says the keys are there. No new input, network surface or dependency.
Human test plan passed on the owner's Compose box (2026-12-05): after the one expected warning on the first start, `docker compose build --no-cache` and `up -d --force-recreate`, `ssh` connected with no host-key warning. The wslc path could not be checked: wslc had no network that day (recorded on TASK-022). Docker Desktop reports the start-up delay as `Connection closed by ::1 port 22222`; the README now names it.

## Implementation plan

_Drafted 2026-12-05 at pick._

1. `Dockerfile`: delete `/etc/ssh/ssh_host_*` after the SSH hardening step, so the image carries no host keys.
2. `entrypoint.sh`, before `exec`: keys live in `/workspace/.ssh-host-keys/` (outside `.home`, which is chowned to the box user; root-owned, 700, files 600). If it holds keys, copy them into `/etc/ssh` (root, 600 / 644); otherwise `ssh-keygen -A` and copy the new keys there. Copying rather than pointing `sshd` at the workspace keeps sshd's permission check passing on mounts that do not keep Unix permissions (Docker Desktop's Windows folders); checked on wslc's mount, where 700/600 hold.
3. `yolobox-wslc.ps1`: drop the `ssh-keygen -R` on every start.
4. README: where the host keys live, that they change only with a new workspace (or once, on the first start after upgrading), and how to clear the old entry then; changelog. Specs `box-image`, `box-startup`, `launchers`.
5. `tests/ssh-host-keys.bats`: the image has no host keys; two starts on one workspace, the second from a different build, show the same fingerprint; a second workspace gets a different one; the key folder is root-only; sshd starts with the keys.
6. Verify on the wslc box: recreate twice, same key, `ssh` without a warning.
