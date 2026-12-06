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

## Acceptance criteria

- [ ] An image build from a working tree with CRLF in a file the image copies fails, naming the file(s) and a safe way to fix the clone (re-check out the named files that have no local changes; never a command that discards uncommitted work)
- [ ] A clean (LF) tree builds as before; CI unaffected
- [ ] Test covering both cases; README troubleshooting note

## Out of scope

- Converting the files during the build instead of failing (would hide the stale clone; decide at plan time if failing proves too harsh)

## Human test plan

- [ ] On Windows: convert one copied file to CRLF (`unix2dos` or an editor), build → the build fails naming it; restore it → the build passes
