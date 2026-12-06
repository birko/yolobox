---
area: box-image
generated-at: 7d9b37fdd77d1cf7e39044a40db02216185b374a
generated-on: 2026-12-06
sources:
  - Dockerfile
  - yolobox-strip-crlf
  - home/yolo/.bash_history
  - home/yolo/.selected_editor
  - home/yolo/.tmux.conf
  - home/yolo/.pi/agent/skills/code-review/SKILL.md
  - home/yolo/.pi/agent/skills/codebase-design/DEEPENING.md
  - home/yolo/.pi/agent/skills/codebase-design/DESIGN-IT-TWICE.md
  - home/yolo/.pi/agent/skills/codebase-design/SKILL.md
  - home/yolo/.pi/agent/skills/domain-modeling/ADR-FORMAT.md
  - home/yolo/.pi/agent/skills/domain-modeling/CONTEXT-FORMAT.md
  - home/yolo/.pi/agent/skills/domain-modeling/SKILL.md
  - home/yolo/.pi/agent/skills/grill-me/SKILL.md
  - home/yolo/.pi/agent/skills/grill-with-docs/SKILL.md
  - home/yolo/.pi/agent/skills/grilling/SKILL.md
  - home/yolo/.pi/agent/skills/implement/SKILL.md
  - home/yolo/.pi/agent/skills/improve-codebase-architecture/HTML-REPORT.md
  - home/yolo/.pi/agent/skills/improve-codebase-architecture/SKILL.md
  - home/yolo/.pi/agent/skills/prototype/LOGIC.md
  - home/yolo/.pi/agent/skills/prototype/SKILL.md
  - home/yolo/.pi/agent/skills/prototype/UI.md
  - home/yolo/.pi/agent/skills/research/SKILL.md
  - home/yolo/.pi/agent/skills/setup-skills/SKILL.md
  - home/yolo/.pi/agent/skills/setup-skills/domain.md
  - home/yolo/.pi/agent/skills/setup-skills/issue-tracker-local.md
  - home/yolo/.pi/agent/skills/setup-skills/triage-labels.md
  - home/yolo/.pi/agent/skills/tdd/SKILL.md
  - home/yolo/.pi/agent/skills/tdd/mocking.md
  - home/yolo/.pi/agent/skills/tdd/tests.md
  - home/yolo/.pi/agent/skills/to-spec/SKILL.md
  - home/yolo/.pi/agent/skills/to-tickets/SKILL.md
  - home/yolo/.pi/agent/skills/wait-what/SKILL.md
  - home/yolo/.pi/agent/skills/wayfinder/SKILL.md
shaped-by: [FEATURE-001, FEATURE-002, FEATURE-003]
shaped-by-derived: true
shaped-by-unresolved: 0
---

# What the sandbox image contains

## Purpose

Defines the Ubuntu 24.04 image every box runs: the container user, a key-only SSH server, the
developer toolset, Node.js, the Claude Code CLI and — when enabled — the .NET SDK and the pi coding
agent with its extensions and skills. Everything a box can do at start-up is bounded by what this
image installs; runtime configuration is layered on later by the container start.

## Requirements

### Requirement: Container user matching the host

The system SHALL create a non-root user named by the `USERNAME` build argument (default `yolo`) with the UID and GID given by `USER_UID` / `USER_GID` (default 1000), removing the stock `ubuntu` user and any user or group already holding those IDs, granting passwordless sudo, and owning an empty `/workspace` directory.

#### Scenario: Build with host IDs

- **Given** the image is built with `USER_UID=1001` and `USER_GID=1001`
- **When** the build completes
- **Then** the user `yolo` has UID 1001 and GID 1001, can run `sudo` without a password, and owns `/workspace`

#### Scenario: Target UID already taken

- **Given** another account in the base image already uses the requested UID
- **When** the image is built
- **Then** that account is removed before the container user is created, so creation does not fail

### Requirement: Key-only, hardened SSH

The system SHALL install an SSH server configured to refuse password and challenge-response logins, refuse root login, allow only the container user, limit login grace time to 20 seconds and authentication attempts to 3, and run in the foreground as the container's default command. The image SHALL carry no SSH host keys; the entrypoint provides them at start.

#### Scenario: Password login attempt

- **Given** a running box
- **When** a client tries to log in with a password
- **Then** the server refuses it; only public-key authentication is accepted

#### Scenario: Root login attempt

- **Given** a running box
- **When** a client tries to log in as `root`
- **Then** the login is refused

#### Scenario: No host keys in the image

- **Given** the built image
- **When** `/etc/ssh` is listed without running the entrypoint
- **Then** no `ssh_host_*` file is there

### Requirement: Authorized keys from GitHub

The system SHALL, when the `GITHUB_USERNAME` build argument is non-empty, download that GitHub account's public keys into the container user's `~/.ssh/authorized_keys` with mode 600, and otherwise leave no authorized keys.

#### Scenario: GitHub username given

- **Given** the image is built with `GITHUB_USERNAME=octocat`
- **When** the build completes
- **Then** `~/.ssh/authorized_keys` holds the keys published at `https://github.com/octocat.keys`

#### Scenario: No GitHub username

- **Given** the image is built without `GITHUB_USERNAME`
- **When** a client connects
- **Then** no key is authorized, so no one can log in over SSH

### Requirement: Developer toolset and runtimes

The system SHALL install, without recommended packages, curl, vim, wget, gpg, python3, unzip, xz-utils, bzip2, file, less, patch, xxd, the SSH client, tmux, sudo, git, jq and gettext-base, and the newest Node.js release of the major version in `NODE_VERSION` (22) taken from the official nodejs.org tarball, failing the build if no such release or no npm is found.

#### Scenario: Only what the box uses

- **Given** the image is built with default arguments
- **When** the container user runs `deepseek_override` without arguments, `git clone` over HTTPS and `curl https://…`
- **Then** each works (the first printing its usage), and neither `software-properties-common` nor systemd is installed

#### Scenario: Node.js resolved from nodejs.org

- **Given** nodejs.org lists Node.js 22 releases
- **When** the image is built
- **Then** the newest 22.x is installed under `/usr/local` and both `node` and `npm` report a version

#### Scenario: Node.js release cannot be resolved

- **Given** the nodejs.org release index returns no 22.x version
- **When** the image is built
- **Then** the build fails instead of falling back to the distribution's older Node.js

### Requirement: Optional extra tools

The system SHALL, when the `INSTALL_EXTRAS` build argument is `true` (the default), install mc, expect, sshpass, screen and libxml2-utils without recommended packages; record the choice in the `INSTALL_EXTRAS` environment variable; and when it is anything else, print `Skipping extra tools` and install none of them.

#### Scenario: Default build

- **Given** the image is built with default arguments
- **When** the container user looks for `mc`, `expect`, `sshpass`, `screen` and `xmllint`
- **Then** all five are installed and `INSTALL_EXTRAS` reads `true`

#### Scenario: Extras switched off

- **Given** the image is built with `INSTALL_EXTRAS=false`
- **When** the container user looks for the same five commands
- **Then** none is installed and `INSTALL_EXTRAS` reads `false`

### Requirement: Optional .NET SDK

The system SHALL, when the `INSTALL_DOTNET` build argument is `true` (the default), add Microsoft's package repository for the Ubuntu release and install `dotnet-sdk-10.0` without recommended packages; record the choice in the `INSTALL_DOTNET` environment variable; and when it is anything else, print `Skipping .NET SDK` and install neither the repository nor the SDK. `DOTNET_ROOT` and the `PATH` entries for it are set either way.

#### Scenario: Default build

- **Given** the image is built with default arguments
- **When** the container user runs `dotnet --version`
- **Then** it reports a 10.x SDK and `INSTALL_DOTNET` reads `true`

#### Scenario: .NET switched off

- **Given** the image is built with `INSTALL_DOTNET=false`
- **When** the container user looks for `dotnet`
- **Then** it is not installed, neither `/usr/share/dotnet` nor `/usr/lib/dotnet` exists, and `INSTALL_DOTNET` reads `false`

### Requirement: Optional pi coding agent and extensions

The system SHALL, when the `INSTALL_PI` build argument is `true` (the default), install `@earendil-works/pi-coding-agent` globally, install the production dependencies of the bundled `anthropic-no-timeout` extension, clone the pi-subagents extension from `PI_SUBAGENTS_REPO` at `PI_SUBAGENTS_REF` and the pi-searxng extension from `PI_SEARXNG_REPO` at `PI_SEARXNG_REF` (building the latter and keeping only its runtime dependencies, without dev or peer dependencies), and fail the build when any of these is missing its entry file; and when `INSTALL_PI` is anything else, skip all of it and print a `Skipping` message instead.

#### Scenario: Default build

- **Given** the image is built with default arguments
- **When** the build completes
- **Then** `pi` is on the PATH and `~/.pi/agent/extensions/` holds `anthropic-no-timeout`, `pi-subagents` and a built `pi-searxng`

#### Scenario: pi switched off

- **Given** the image is built with `INSTALL_PI=false`
- **When** the build runs
- **Then** no pi package or extension is installed and the log shows `Skipping` lines for each step

#### Scenario: Extension source unusable

- **Given** `PI_SEARXNG_REF` names a ref whose build produces no `dist/index.js`
- **When** the image is built with `INSTALL_PI=true`
- **Then** the build fails, naming the repository and ref

### Requirement: Optional browser stack

The system SHALL, when the `INSTALL_BROWSER` build argument is `true` (default `false`), install Playwright's Chromium for the release in `PLAYWRIGHT_VERSION` (default 1.65.1) under `/opt/ms-playwright` with its system dependencies and no headless shell, link it as `/usr/local/bin/chromium`, and install Xvfb, x11vnc, noVNC with websockify and fonts, Playwright MCP (`PLAYWRIGHT_MCP_VERSION`, default 0.0.86) and Chrome DevTools MCP (`CHROME_DEVTOOLS_MCP_VERSION`, default 1.13.0), and the `box-browser` skill under `/opt/yolobox/skills`, all usable by the container user; record the choice in the `INSTALL_BROWSER` environment variable; start none of it; and otherwise print `Skipping browser stack` and install nothing for it.

#### Scenario: Default build

- **Given** the image is built with default arguments
- **When** the container user looks for `chromium`, `Xvfb`, `x11vnc` or `websockify`
- **Then** none is installed and `INSTALL_BROWSER` reads `false`

#### Scenario: Browser commands only with the stack

- **Given** the image is built with default arguments
- **When** the container user looks for `browser-start`, `browser-stop`, `browser-mcp` or `/opt/yolobox/skills/box-browser`
- **Then** none exists; with `INSTALL_BROWSER=true` the commands are in `/usr/local/bin` and the skill is in place

#### Scenario: Built with the browser stack

- **Given** the image is built with `INSTALL_BROWSER=true`
- **When** the container user runs `chromium --headless=new --no-sandbox --dump-dom` on a local page
- **Then** the page is rendered, and `Xvfb`, `x11vnc`, `websockify` and noVNC's `vnc.html` are present

### Requirement: No Windows line endings in shipped files

The system SHALL install `yolobox-strip-crlf` into `/usr/local/bin` and, during the build, remove the carriage return before each line end from every text file copied into the user's home and from the box's own files in `/usr/local/bin` (`entrypoint.sh`, `deepseek_override`, `lifecycle-skills-update`, the browser commands) and `/opt/yolobox/skills`, keeping each file's owner and mode and naming every file it changed in the build log; binary files and symlinked directories are left alone.

#### Scenario: Built from a clone with Windows line endings

- **Given** the working tree holds `home/yolo/.local/bin/deepseek_override` and `entrypoint.sh` with Windows line endings
- **When** the image is built
- **Then** the build log names both files, and in the box `deepseek_override` runs and no shipped file contains a carriage return

#### Scenario: Clean clone

- **Given** every file in the working tree has Unix line endings
- **When** the image is built
- **Then** nothing is changed and no such line appears in the log

### Requirement: Claude Code and shell conveniences

The system SHALL install the Claude Code CLI as the container user, put `~/.local/bin` on that user's PATH, alias `claude` to `claude --dangerously-skip-permissions`, install the `deepseek_override` and `lifecycle-skills-update` commands into `/usr/local/bin`, install the Tmux Plugin Manager, and copy the repository's `home/yolo/` tree (tmux configuration, shell history, editor choice, pi skills) into the user's home.

#### Scenario: Interactive login shell

- **Given** a user logged in over SSH
- **When** they type `claude`
- **Then** Claude Code starts with permission prompts skipped

#### Scenario: Shipped pi skills

- **Given** a freshly built image
- **When** the user's home is inspected before the first start
- **Then** `~/.pi/agent/skills/` holds the skills from `home/yolo/.pi/agent/skills/`, including `grill-me`, `tdd` and `code-review`

### Requirement: Start-up contract

The system SHALL work in `/workspace` by default, expose port 22, and start every container through `/usr/local/bin/entrypoint.sh` (with Windows line endings stripped at build time) followed by `sshd -D`, carrying the `USERNAME` and `INSTALL_PI` build values into the container environment.

#### Scenario: Container start

- **Given** an image built from this Dockerfile
- **When** a container is started with no command
- **Then** the entrypoint runs first and then hands over to the SSH server in the foreground
