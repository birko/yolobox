---
area: launchers
generated-at: 8bcdd5c4c896708adc3c22d8a9c9771f6172c788
generated-on: 2026-12-28
sources:
  - docker-compose.yml
  - docker-compose.yml.template
  - yolobox-redeploy.sh
  - yolobox-wslc.ps1
  - .env.example
  - .env.wsl.example
shaped-by: [FEATURE-001, FEATURE-002, FEATURE-003]
shaped-by-derived: true
shaped-by-unresolved: 0
---

# Launching a box - Docker Compose, redeploy script, WSL containers

## Purpose

The three ways a user builds and starts a box on their machine — Docker Compose, a one-shot Docker
redeploy script, and a Windows script for the built-in WSL container runtime — and the settings
files that configure them. Each turns the user's settings into build arguments, runtime
environment, a published SSH port and a mounted workspace.

## Requirements

### Requirement: Docker Compose launch

The system SHALL, through `docker-compose.yml`, build the image from the repository's Dockerfile with `USERNAME` (from `YOLO_USERNAME`, default `yolo`), `USER_UID` / `USER_GID` (from `HOST_UID` / `HOST_GID`, default 1000), `GITHUB_USERNAME`, `INSTALL_PI`, `INSTALL_DOTNET` and `INSTALL_EXTRAS` (each default `true`), `INSTALL_BROWSER` (default `false`) and, only when set, `PI_SUBAGENTS_REPO` / `PI_SUBAGENTS_REF` / `PI_SEARXNG_REPO` / `PI_SEARXNG_REF` and the three `PLAYWRIGHT_VERSION` / `PLAYWRIGHT_MCP_VERSION` / `CHROME_DEVTOOLS_MCP_VERSION` pins; name the image `DOCKER_IMAGE` (default `yoloimage`) and the container and hostname `CONTAINER_NAME` (default `yolo-claudecode`); pass `HOST_UID`, `HOST_GID`, `LLM_ENDPOINT`, `LLM_API_KEY`, `LLM_API`, the four `CLAUDE_*` settings, `SEARXNG_URL` and the three `LIFECYCLE_SKILLS*` settings into the container; publish container port 22 on `HOST_PORT` (default 22222) and port 3000 on `127.0.0.1`:`APP_PORT` (default 4300, localhost only); mount `WORKSPACE_PATH` (default `$HOME/workspace/<container name>`, with `USERPROFILE` in place of an unset `HOME`, as in PowerShell) at `/workspace`; and restart the container unless it was stopped.

#### Scenario: Defaults

- **Given** an `.env` that only sets `GITHUB_USERNAME`
- **When** the user runs `docker compose up -d`
- **Then** container `yolo-claudecode` runs from image `yoloimage`, SSH is on host port 22222 and `$HOME/workspace/yolo-claudecode` is mounted at `/workspace`

#### Scenario: Windows without WORKSPACE_PATH

- **Given** PowerShell, where `HOME` is not set, and no `WORKSPACE_PATH`
- **When** the user runs `docker compose up -d`
- **Then** `%USERPROFILE%\workspace\yolo-claudecode` is mounted at `/workspace`, not a path inside Docker Desktop's VM

#### Scenario: Extension fork from .env

- **Given** `PI_SUBAGENTS_REF=<tag>` in `.env`
- **When** the image is built through Compose
- **Then** the build checks out pi-subagents at that tag; with it unset, the Dockerfile's default applies

#### Scenario: Second box side by side

- **Given** a second `.env` with a different `COMPOSE_PROJECT_NAME`, `CONTAINER_NAME` and `HOST_PORT`
- **When** both are started
- **Then** two boxes run with separate SSH ports and workspaces

### Requirement: One-shot Docker redeploy

The system SHALL, through `yolobox-redeploy.sh -n <name> [-i <image>] [-p <port>]`, stop and remove any container with that name, then start a new one from the image (default `yoloimage`) with SSH on the port (default 22222), `$HOME/workspace/<name>` mounted at `/workspace`, the invoking user's UID and GID passed as `HOST_UID` / `HOST_GID`, and the name as hostname; it SHALL print usage and exit with an error when `-n` is missing.

#### Scenario: Redeploy an existing box

- **Given** a running container `my-yolobox`
- **When** the user runs `./yolobox-redeploy.sh -n my-yolobox -p 22223`
- **Then** the old container is removed and a new one runs with SSH on 22223 and the same workspace

#### Scenario: Missing name

- **Given** no `-n` option
- **When** the script runs
- **Then** it prints an error and the usage text and exits with status 1

### Requirement: WSL containers launch on Windows

The system SHALL, through `yolobox-wslc.ps1`, read settings from the shell environment, then `.env.wsl` (or `-EnvFile`), then built-in defaults (SSH port 33333, app port 4444, container `wsl-yolo-claudecode`, image `wsl-yoloimage`, workspace `%USERPROFILE%\workspace\<container>`); build the image when `-Build` is given or it does not exist, passing `USERNAME`, `GITHUB_USERNAME`, `INSTALL_PI`, `INSTALL_DOTNET` and `INSTALL_EXTRAS` (each default `true`), `INSTALL_BROWSER` (default `false`), any set `PI_SUBAGENTS_*` / `PI_SEARXNG_*` values and browser version pins, and `USER_UID` / `USER_GID` from any set `HOST_UID` / `HOST_GID` when the installed `wslc` supports build arguments; recreate the container with SSH and app port 3000 published, the workspace mounted, and every non-empty runtime setting passed with `host.docker.internal` rewritten to `host.wslc.internal`; wait up to 180 seconds until the SSH port answers with a greeting starting `SSH-` (an accepted connection that sends nothing does not count); and print how to connect, which with `INSTALL_BROWSER=true` includes `-L <BROWSER_PORT>:localhost:6080` (default 6080, or `-BrowserPort`) and the noVNC address, the same SSH arguments `-Connect` uses. With `-Connect` it SHALL open the SSH session only when the greeting came, and otherwise warn with the log command and not connect. It SHALL stop with an error when `wslc` is not installed.

#### Scenario: First run

- **Given** `.env.wsl` copied from `.env.wsl.example` and no image yet
- **When** the user runs `.\yolobox-wslc.ps1 -Connect`
- **Then** the image is built, the container starts with SSH on 33333 and app port 4444, and an SSH session opens

#### Scenario: Browser view through the SSH session

- **Given** `.env.wsl` with `INSTALL_BROWSER=true` and `BROWSER_PORT=6081`
- **When** the user runs `.\yolobox-wslc.ps1 -Connect`
- **Then** the SSH session forwards local port 6081 to the box's port 6080, and the printed lines show the tunnel and `http://localhost:6081/vnc.html?autoconnect=true&resize=scale`

#### Scenario: Box still starting

- **Given** a new container whose SSH port accepts connections but whose `sshd` has not started yet
- **When** the user runs `.\yolobox-wslc.ps1 -Connect`
- **Then** the script keeps waiting, prints `Ready:` once the port sends `SSH-`, and then opens the session; if no greeting comes within 180 seconds it warns with `wslc container logs <container>` and does not connect

#### Scenario: Host alias in a setting

- **Given** `LLM_ENDPOINT=http://host.docker.internal:11434`
- **When** the container is started by the script
- **Then** the container receives `LLM_ENDPOINT=http://host.wslc.internal:11434`

#### Scenario: Tear down

- **Given** a running WSL box
- **When** the user runs `.\yolobox-wslc.ps1 -Down`
- **Then** the container is stopped and removed and the workspace folder is kept

### Requirement: Mirrored WSL networking on first run

The system SHALL, unless `-SkipWslConfig` is given, create `%USERPROFILE%\.wslconfig` with `networkingMode=mirrored` when the file does not exist and offer to run `wsl --shutdown`, and only warn when the file exists without that setting.

#### Scenario: No WSL config yet

- **Given** no `%USERPROFILE%\.wslconfig`
- **When** the script runs
- **Then** the file is created with mirrored networking and the user is asked whether to restart WSL now

### Requirement: Settings templates

The system SHALL ship `.env.example` and `.env.wsl.example` as copy-to-use templates listing the launch, host-user, LLM, Claude Code local-LLM and SearXNG settings with their defaults, and `docker-compose.yml.template` as a minimal fixed-value Compose example.

#### Scenario: Starting from a template

- **Given** a fresh checkout
- **When** the user copies `.env.example` to `.env`
- **Then** `docker compose up -d` works with the template's values
