---
area: box-startup
generated-at: 51c259387a66d114f75f0e3193120bc65e34df4d
generated-on: 2026-12-02
sources:
  - entrypoint.sh
shaped-by: []
shaped-by-derived: true
shaped-by-unresolved: 0
---

# Container start - user remap and home persistence

## Purpose

What every container does before its SSH server starts: make the container user match the owner
of the host's workspace so files stay readable on both sides, and keep selected parts of the
user's home (agent logins and settings, shell history, tmux state) in the workspace volume so they
survive the container being recreated. The agent-configuration part of the same start-up is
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

The system SHALL keep `.tmux.conf`, `.claude.json`, `.bash_history`, `.tmux`, `.pi`, `.claude` and `.local/share/tmux/resurrect` under `/workspace/.home` and replace each one in the user's home with a symlink to it: on the first start an item that exists in the image is moved there (seeding it), a missing directory is created empty, and a missing file is left as a dangling link; on later starts the copy already in `/workspace/.home` is used and the image's version of that item is deleted.

#### Scenario: First start on an empty workspace

- **Given** a new workspace with no `/workspace/.home`
- **When** the container starts
- **Then** the image's `.pi`, `.tmux`, `.tmux.conf` and `.bash_history` are moved into `/workspace/.home` and the home paths become symlinks to them

#### Scenario: Recreated container with an existing workspace

- **Given** a workspace whose `/workspace/.home/.pi` came from an earlier container
- **When** a container from a newly built image starts on it
- **Then** `~/.pi` links to the earlier copy, and the newer image's `~/.pi` content (extensions, skills) is discarded

#### Scenario: Agent login survives a recreate

- **Given** the user logged in to Claude Code in an earlier container
- **When** the container is recreated on the same workspace
- **Then** `~/.claude` and `~/.claude.json` still hold that login

### Requirement: Hand over to the main process

The system SHALL, after start-up configuration, replace itself with the command it was given (by default the SSH server in the foreground), and stop the start-up at the first failing command that is not explicitly tolerated.

#### Scenario: Default command

- **Given** a container started without a command
- **When** the entrypoint finishes
- **Then** `sshd -D` becomes the container's main process
