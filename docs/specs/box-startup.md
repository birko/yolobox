---
area: box-startup
generated-at: 7d9b37fdd77d1cf7e39044a40db02216185b374a
generated-on: 2026-12-06
sources:
  - entrypoint.sh
  - home/yolo/.local/bin/lifecycle-skills-update
  - home/yolo/.local/bin/browser-start
  - home/yolo/.local/bin/browser-stop
  - home/yolo/.local/bin/browser-mcp
  - skills/box-browser/SKILL.md
shaped-by: [FEATURE-001, FEATURE-002]
shaped-by-derived: true
shaped-by-unresolved: 0
---

# Container start - user remap, home persistence and optional skills

## Purpose

What every container does before its SSH server starts: make the container user match the owner
of the host's workspace so files stay readable on both sides, and keep selected parts of the
user's home (agent logins and settings, shell history, tmux state) in the workspace volume so they
survive the container being recreated; on request, also fetch the project-lifecycle skills for the
agents. The agent-configuration part of the same start-up is
specified in `local-llm-wiring`.

## Requirements

### Requirement: Align the container user with the host user

The system SHALL choose a target UID/GID from `HOST_UID` / `HOST_GID` when set, otherwise from the owner of the `/workspace` mount when that owner is not root, otherwise keep the current IDs, and change the container user's UID and GID to the target, printing a remap line and continuing with a warning when an ID is already in use.

#### Scenario: Host IDs passed explicitly

- **Given** a container started with `HOST_UID=1001` and `HOST_GID=1001` from an image built with 1000/1000
- **When** the container starts
- **Then** the user is remapped to 1001/1001 and the log shows `entrypoint: remapping`

#### Scenario: Detected from the workspace owner

- **Given** no `HOST_UID` / `HOST_GID` and a `/workspace` mount owned by 1002:1002
- **When** the container starts
- **Then** the user is remapped to 1002/1002

#### Scenario: Root-owned workspace

- **Given** no `HOST_UID` / `HOST_GID` and a `/workspace` owned by root
- **When** the container starts
- **Then** the user keeps the IDs the image was built with

### Requirement: Reconcile file ownership by state

The system SHALL, on every start, give every file in the user's home that is not owned by the user's effective UID/GID to that UID/GID; when the user was remapped during this start, also re-own the files in `/workspace` that belonged to the previous UID or GID; and always make the user own `/workspace` itself.

#### Scenario: Home left inconsistent by an earlier start

- **Given** files in the user's home owned by a different UID, with no remap needed this start
- **When** the container starts
- **Then** those files are re-owned to the user

#### Scenario: Files from other owners in the workspace

- **Given** a remap from 1000 to 1001 and `/workspace` files owned by 1000 and by 1005
- **When** the container starts
- **Then** the files owned by 1000 move to 1001 and the files owned by 1005 are left alone

### Requirement: Persist selected home items in the workspace

The system SHALL keep `.tmux.conf`, `.claude.json`, `.bash_history`, `.tmux`, `.pi`, `.claude` and `.local/share/tmux/resurrect` under `/workspace/.home` and replace each one in the user's home with a symlink to it: on the first start an item that exists in the image is moved there (seeding it), a missing directory is created empty, and a missing file is left as a dangling link; on later starts the copy already in `/workspace/.home` is used and the image's version of that item is deleted, after the image-owned part of `.pi` is refreshed as the next requirement says; and on every start remove the carriage return before each line end from the workspace copies of `.tmux.conf` and `.bash_history`, keeping their content, owner and mode, and log `entrypoint: yolobox-strip-crlf: removed Windows line endings from <file>` for each file changed.

#### Scenario: First start on an empty workspace

- **Given** a new workspace with no `/workspace/.home`
- **When** the container starts
- **Then** the image's `.pi`, `.tmux`, `.tmux.conf` and `.bash_history` are moved into `/workspace/.home` and the home paths become symlinks to them

#### Scenario: Recreated container with an existing workspace

- **Given** a workspace whose `/workspace/.home/.pi` came from an earlier container
- **When** a container from a newly built image starts on it
- **Then** `~/.pi` links to the earlier copy, updated with the newer image's extensions and shipped skills

#### Scenario: Workspace copy with Windows line endings

- **Given** a workspace whose `/workspace/.home/.tmux.conf` an earlier image seeded with Windows line endings
- **When** the container starts
- **Then** the file keeps its lines and owner without the carriage returns, and the log names it

#### Scenario: Agent login survives a recreate

- **Given** the user logged in to Claude Code in an earlier container
- **When** the container is recreated on the same workspace
- **Then** `~/.claude` and `~/.claude.json` still hold that login

### Requirement: Refresh image-owned ~/.pi content from a new image

The system SHALL treat every direct child of `~/.pi/agent/extensions/` and `~/.pi/agent/skills/` in the image as image-owned, record them in `~/.pi/.yolobox-shipped` with a metadata stamp when the workspace is first seeded, and, when a new container finds an existing `/workspace/.home/.pi` and a stamp that differs from its image's, put each image-owned item in place in the workspace — an extension as the image's link into `/opt/yolobox/pi-extensions` (replacing a directory an older image copied there), a skill as a copy of the image's directory — remove items the previous list named that the image no longer ships, leave links someone else made and anything not on the lists untouched, and write the new list and stamp. The extensions themselves stay in the image, so the workspace holds only the links.

#### Scenario: Newer image changes a shipped skill and drops another

- **Given** a workspace seeded by an earlier image, and a newer image whose `tdd` skill changed and which no longer ships `wait-what`
- **When** a container from the newer image starts on it
- **Then** `~/.pi/agent/skills/tdd` holds the newer version, `wait-what` is gone, and the log says the image-owned content was refreshed

#### Scenario: User state is kept

- **Given** a workspace with a user-written `models.json`, a user skill `my-own` and a generated `pi-searxng/config.json`
- **When** a container from a newer image starts on it
- **Then** all three are unchanged

#### Scenario: Extensions are links, not copies

- **Given** a workspace on a Windows folder
- **When** a box starts on it, or a rebuilt image starts on it
- **Then** `~/.pi/agent/extensions/<name>` are links to `/opt/yolobox/pi-extensions/<name>` and no extension files are copied (measured: first start 8.2 s, persisted `~/.pi` 144 KB)

#### Scenario: Extension copied by an older image

- **Given** a workspace where an older image copied `pi-subagents` in as a directory
- **When** a container from a newer image starts on it
- **Then** the directory is replaced by the link

#### Scenario: Same image recreated

- **Given** a workspace last refreshed from this same image
- **When** the container is recreated
- **Then** nothing is copied and no refresh is logged

#### Scenario: Lifecycle skill linked over a shipped name

- **Given** a shipped skill name whose path in the workspace is a symlink
- **When** a newer image refreshes the workspace
- **Then** the symlink is left in place

### Requirement: Browser tools for agents

The system SHALL, on every start of a box with the browser stack, register two MCP servers in the `mcpServers` maps of `~/.claude.json` and (with pi) `~/.pi/agent/mcp.json` — `playwright` and `chrome-devtools`, both with command `browser-mcp` — and link the `box-browser` skill from `/opt/yolobox/skills` into `~/.claude/skills` and `~/.pi/agent/skills`; on a box without it, remove only entries whose command is `browser-mcp` and only skill links to that path. `browser-mcp` SHALL run the named server attached to `http://127.0.0.1:9222` (Chrome DevTools MCP with usage statistics and CrUX lookups off), relay its stdio unchanged, and run `browser-start` (output to stderr) when the first `tools/call` arrives, so that listing tools starts no browser. `browser-start` SHALL let only one start run at a time.

#### Scenario: Registered with the browser stack

- **Given** a box built with `INSTALL_BROWSER=true`
- **When** it starts
- **Then** both files list `playwright` and `chrome-devtools` with command `browser-mcp`, and `box-browser` is linked for Claude Code and pi

#### Scenario: Browser started by the first tool call

- **Given** an agent session that has started both servers and listed their tools
- **When** the agent calls `browser_navigate`
- **Then** the browser starts, the page loads, and Chrome DevTools MCP lists the same page; before that call no browser process ran

#### Scenario: Rebuilt without the browser stack

- **Given** a workspace where a browser build registered the servers, next to a server of the user's own
- **When** a box without the browser stack starts on it
- **Then** the two browser entries and the skill links are gone and the user's own server entry is still there

### Requirement: Fetch the project-lifecycle skills on request

The system SHALL, when `LIFECYCLE_SKILLS` is `true`, write `LIFECYCLE_SKILLS_REPO` and `LIFECYCLE_SKILLS_REF` to `/etc/yolobox/lifecycle-skills.env` and run `lifecycle-skills-update` as the container user, which clones the repository (default `https://github.com/birko/project-lifecycle-skills`) into `/workspace/.home/project-lifecycle-skills` or, when a clone exists, points it at the configured repository and fetches; checks out the ref detached (a branch, tag or commit; empty = the repository's default branch); runs its `install.sh`, and when pi is installed first moves every real directory in `~/.pi/agent/skills/` named like a skill in the repository's `skills/` or `skills-pi/` to `~/.pi/agent/skills-disabled/` and then runs its `pi-install.sh`; and prints one summary line. When the command fails, the start SHALL continue, printing a warning and that `lifecycle-skills-update` retries; the command reads its settings from that file, and from its environment only when the file is absent, so an edited file wins over the values a `docker exec` shell inherited; it never prompts for credentials. When `LIFECYCLE_SKILLS` is not `true`, nothing is fetched.

#### Scenario: Off by default

- **Given** no `LIFECYCLE_SKILLS` setting
- **When** the container starts
- **Then** nothing is cloned and the log has no lifecycle line

#### Scenario: First start with the option on

- **Given** `LIFECYCLE_SKILLS=true` and a reachable repository
- **When** the container starts
- **Then** the repository is cloned into `/workspace/.home/project-lifecycle-skills` and its skills are linked into `~/.claude/skills` and `~/.pi/agent/skills`, owned by the user

#### Scenario: Later start

- **Given** an existing clone and a repository that gained a skill
- **When** the container starts
- **Then** the clone is updated, not cloned again, and the new skill is linked

#### Scenario: Pinned ref

- **Given** `LIFECYCLE_SKILLS_REF` naming a commit
- **When** the container starts
- **Then** the clone is checked out at that commit

#### Scenario: Fetch fails, then retried

- **Given** `LIFECYCLE_SKILLS=true` and a repository that cannot be reached
- **When** the container starts
- **Then** the box still starts, the log warns that the skills were not updated and names `lifecycle-skills-update`, and running that command after the setting is fixed installs the skills

#### Scenario: A name pi already ships

- **Given** pi already has a real skill directory with the same name as a lifecycle skill
- **When** the skills are installed
- **Then** pi's own directory is moved to `~/.pi/agent/skills-disabled/`, the lifecycle version is linked in its place, and one line says so; a later run finds the link and moves nothing

### Requirement: Start and stop the browser on request

The system SHALL, in an image with the browser stack, let the container user run `browser-start`, which starts a virtual display `:99`, a VNC server on it (`127.0.0.1:5900`, no password), noVNC on `127.0.0.1:6080` and Chromium on that display with `--no-sandbox`, its DevTools endpoint on `127.0.0.1:9222` and its profile in `/workspace/.home/browser-profile` (stale profile locks removed first); waits until each answers; and prints how to view it through `ssh -L 6080:localhost:6080`. When it is already running, `browser-start` says so and starts nothing; `browser-stop` ends all four, or says nothing is running. Nothing of it starts with the container.

#### Scenario: Start

- **Given** a running box built with `INSTALL_BROWSER=true`
- **When** the user runs `browser-start`
- **Then** `http://127.0.0.1:6080/vnc.html` and `http://127.0.0.1:9222/json/version` answer inside the box, and nothing listens on any other address

#### Scenario: Started twice

- **Given** the browser is running
- **When** the user runs `browser-start` again
- **Then** it reports `already running` and no second display is started

#### Scenario: Stop

- **Given** the browser is running
- **When** the user runs `browser-stop`
- **Then** no display, VNC, noVNC or Chromium process is left and nothing listens on 5900, 6080 or 9222

### Requirement: Keep the SSH host keys with the workspace

The system SHALL keep the SSH host keys in `/workspace/.ssh-host-keys/` (owned by root, mode 700, private keys 600): on every start it copies the keys found there into `/etc/ssh`, generates only the key types missing from it (announcing `generated new SSH host keys` when it does), and copies the full set back, so a box keeps its host key across image rebuilds and container recreates and a new workspace gets new keys.

#### Scenario: First start on a new workspace

- **Given** a workspace with no `.ssh-host-keys` folder
- **When** a box starts on it
- **Then** new RSA, ECDSA and Ed25519 host keys are generated, stored root-only in `/workspace/.ssh-host-keys/` and used by the SSH server

#### Scenario: Rebuilt image on an existing workspace

- **Given** a workspace whose box was started before
- **When** a box from a different build of the image starts on it
- **Then** the SSH server presents the same host key as before and nothing is generated

#### Scenario: A key type is missing

- **Given** a workspace whose `.ssh-host-keys` folder lacks the RSA key
- **When** a box starts on it
- **Then** only an RSA key is generated and the other keys are kept

### Requirement: Hand over to the main process

The system SHALL, after start-up configuration, replace itself with the command it was given (by default the SSH server in the foreground), and stop the start-up at the first failing command that is not explicitly tolerated.

#### Scenario: Default command

- **Given** a container started without a command
- **When** the entrypoint finishes
- **Then** `sshd -D` becomes the container's main process
