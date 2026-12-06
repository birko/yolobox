---
id: TASK-023
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-06
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [FIELD-006]
pr: null
github-issue: null
jira-key: null
---

# Windows line endings in a clone reach the image unnoticed

## Context

Found 2026-12-06 while testing TASK-016 on the owner's Windows machine. `deepseek_override` failed in every
image built there with

```
/usr/bin/env: 'python3\r': No such file or directory
```

The repository is correct (`.gitattributes`: `* text=auto eol=lf`, every file stored with LF), but the owner's
clone, checked out with `core.autocrlf=true` before `.gitattributes` existed, still had CRLF in 40 working-tree
files: `home/yolo/.local/bin/deepseek_override`, `yolobox-redeploy.sh`, `home/yolo/.tmux.conf`,
`home/yolo/.selected_editor`, `home/yolo/.bash_history`, the pi skills under `home/yolo/.pi/agent/skills/`, the
`anthropic-no-timeout` `package.json`, and others. Git reports no change for such files, so nothing shows it.
`COPY home/yolo/` put them into the image as they were. Only `entrypoint.sh` is protected (`sed -i 's/\r$//'`
in the Dockerfile). The owner's clone was fixed by re-checking the files out; any other Windows clone made
before `.gitattributes` has the same problem.

Fixing the clone is not enough for an existing box: the entrypoint keeps the workspace copies of
`.tmux.conf` and `.bash_history` (`LINK_FILES`, under `/workspace/.home`) across rebuilds, so after the
rebuild tmux still failed with `/workspace/.home/.tmux.conf:5: unknown command:`. The owner's copy was
unedited (identical to the repo's apart from CR) and was fixed in place with `sed -i 's/\r$//'`;
`/workspace/.home/.bash_history` still has 3 lines ending in CR (the seeded entries).

## Acceptance criteria

- [ ] An image build from a working tree with CRLF in a file the image copies fails, naming the file(s) and a safe way to fix the clone (re-check out the named files that have no local changes; never a command that discards uncommitted work)
- [ ] A clean (LF) tree builds as before; CI unaffected
- [ ] A workspace already holding a CRLF copy of a persisted home file is repaired or clearly reported (decide at plan time; only strip CR, never replace the user's content)
- [ ] Test covering these cases; README troubleshooting note

## Out of scope

- Converting the files during the build instead of failing (would hide the stale clone; decide at plan time if failing proves too harsh)

## Human test plan

- [ ] On Windows: convert one copied file to CRLF (`unix2dos` or an editor), build → the build fails naming it; restore it → the build passes
