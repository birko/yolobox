---
id: TASK-023
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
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

_Revised 2026-12-06 at pick, by the owner's choice: strip and report rather than fail the build, and repair the workspace copies rather than only warn. The Dockerfile already stripped CR from four scripts; this makes it cover everything the image ships._

- [x] An image build from a working tree with CRLF in a file the image ships removes the CR and names each such file in the build log
- [x] A clean (LF) tree builds as before, with no such message; CI unaffected
- [x] At start, the box removes trailing CR from the workspace copies of `.tmux.conf` and `.bash_history`, keeping their content, owner and mode, and logs a line naming each file it repaired
- [x] Tests for the stripping and the start-time repair; README troubleshooting note

## Out of scope

- Failing the build instead (decided against at pick)
- Other files under `/workspace/.home` (`.claude.json` is JSON, which tolerates CR; `.pi/` holds links and user state)

## Human test plan

- [x] On Windows: convert `home/yolo/.local/bin/deepseek_override` to CRLF (an editor, or `unix2dos`), build → the log names it and `deepseek_override` in the box prints its usage; restore the file → no such message
  - **Passed 2026-12-28:** the CRLF build was run by the agent from a copy of the tree with 4 CRLF files (`deepseek_override`, `.tmux.conf` and their `/usr/local/bin` and entrypoint counterparts): each was named in the build log, and `deepseek_override` printed its usage. On the owner's Windows machine, a Compose rebuild from the clean clone logged nothing at build and `entrypoint: yolobox-strip-crlf: removed Windows line endings from /workspace/.home/.bash_history` at start. In that box `deepseek_override` printed its usage, tmux started with the owner's `.tmux.conf` without a warning, and no CR was left in either workspace file.

## Outcome

- `yolobox-strip-crlf` (installed to `/usr/local/bin`) removes CR at line ends from text files in place, keeping owner and mode, and names each file it changes. The build runs it on the home right after `COPY home/yolo/` and on the box's own files after the last `COPY`, replacing three per-file `sed` lines. The entrypoint runs it on the workspace `.tmux.conf` and `.bash_history` at each start.
- Close review: the script first selected files with a CR anywhere in them, so a file with a CR in the middle of a line was reported as repaired on every start. It now selects only files with a CR at a line end, and `tests/crlf.bats` pins this; the test failed on the old image.
- AGENTS.md gained the convention that every file the image copies goes through the script.

## Implementation plan

_Drafted 2026-12-06 at pick._

1. `yolobox-strip-crlf` (repo root, beside `entrypoint.sh`; installed to `/usr/local/bin`): removes trailing CR from the text files under the given paths, rewriting each in place so owner and mode stay, and names every file it changed. Does not follow symlinks.
2. `Dockerfile`: copy the script first (stripping itself with `sed`, as `entrypoint.sh` is today); run it on `/home/${USERNAME}` right after `COPY home/yolo/`, before anything else lands there; one step after the last `COPY` runs it on the box's own files in `/usr/local/bin` and `/opt/yolobox/skills`, replacing the three per-file `sed` lines.
3. `entrypoint.sh`: after the `LINK_FILES` links, run it on `/workspace/.home/.tmux.conf` and `.bash_history`.
4. `tests/crlf.bats`: the script (CRLF removed, LF file untouched, owner/mode kept, file named); a start on a workspace with a CRLF `.tmux.conf` repairs it and logs it; no file the image ships contains CR.
5. README troubleshooting note and changelog; `/specs regen` box-image and box-startup.
