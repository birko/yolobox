# YoloBox

A sandboxed Docker environment for running Claude Code in autonomous mode (`claude --dangerously-skip-permissions`) without risking your host system.

## Why YoloBox?

When using Claude Code's "yolo mode", the AI can execute arbitrary commands without confirmation. YoloBox provides a safe sandbox:

- **Isolated from host**: The container cannot access your host filesystem, home directory, or system files
- **Workspace only**: Only the explicitly mounted `/workspace` directory is accessible
- **Full internet access**: The container can download packages, clone repos, and make API calls
- **Disposable**: Destroy and recreate the container at any time without affecting your host

### Security Model

**What it protects against:**
- Accidental deletion or modification of files outside the workspace
- System-level changes to your host machine
- Access to your host credentials, SSH keys, or config files

**What it does NOT protect against:**
- Data exfiltration (the container has internet access)
- Malicious code reading files within the mounted workspace
- Network-based attacks originating from the container

**Do NOT put credentials inside the container.** This includes API keys, SSH private keys, cloud credentials, or any secrets. If credentials are needed, use environment variables passed at runtime and understand they could potentially be exfiltrated.

## Features

- **Base**: Ubuntu 24.04
- **Node.js**: Latest LTS version
- **.NET** (optional): SDK 10.0, on by default; build with `INSTALL_DOTNET=false` to leave it out
- **Claude Code CLI**: Pre-installed
- **pi-coding-agent** (optional): `@earendil-works/pi-coding-agent` with a body-timeout patch for slow LLM backends — see [pi-coding-agent](#pi-coding-agent-optional)
- **anthropic-no-timeout extension** (optional): Custom Anthropic provider with disabled body timeout for long streaming responses — see [anthropic-no-timeout Extension](#anthropic-no-timeout-extension-optional)
- **SSH Server**: Hardened configuration with key-based authentication only
- **Development Tools**: vim, git, tmux, curl, wget, jq, and more; the rarely used mc, expect, sshpass, screen and libxml2-utils are an option (`INSTALL_EXTRAS`, on by default)
- **Runs on Docker or WSL containers**: Docker / Docker Compose everywhere, or Windows' built-in `wslc` runtime without Docker Desktop — see [Using WSL Containers on Windows](#using-wsl-containers-on-windows-wslc)

## Build Arguments

| Argument | Default | Description |
|----------|---------|-------------|
| `USERNAME` | `yolo` | The non-root user created in the container |
| `GITHUB_USERNAME` | (empty) | If set, fetches SSH public keys from GitHub for authentication |
| `INSTALL_PI` | `true` | Set to `false` to skip installing `pi-coding-agent`, its patch, and the `anthropic-no-timeout` extension |
| `INSTALL_DOTNET` | `true` | Set to `false` to leave out the .NET 10 SDK (about 650 MB) |
| `INSTALL_EXTRAS` | `true` | Set to `false` to leave out `mc`, `expect`, `sshpass`, `screen` and `libxml2-utils` |

## Usage

### Build the Image

```bash
# Basic build
docker build -t yoloimage .

# With GitHub SSH key authentication
docker build --build-arg GITHUB_USERNAME=your-github-username -t yoloimage .

# With custom username
docker build --build-arg USERNAME=myuser --build-arg GITHUB_USERNAME=your-github-username -t yoloimage .
```
Note: If you are using docker compose, the image will be built automatically on `docker compose up` if it doesn't exist. You can also force a rebuild with `docker compose up --build`.

### Run the Container

```bash
# Run with SSH exposed on port 22222
docker run -d -p 22222:22 --name mycontainer yoloimage

# Run with a workspace volume mounted
docker run -d -p 22222:22 -v $(pwd)/workspace:/workspace --name mycontainer yoloimage
```

### Using the Redeploy Script

The `yolobox-redeploy.sh` script simplifies container management by stopping any existing container and starting a fresh one:

```bash
# Basic usage (uses default image 'yoloimage' and port 22222)
./yolobox-redeploy.sh -n my-yolobox

# With custom port
./yolobox-redeploy.sh -n my-yolobox -p 22223

# With custom image
./yolobox-redeploy.sh -n my-yolobox -i mycustomimage

# Show help
./yolobox-redeploy.sh -h
```

The script automatically mounts a workspace directory based on the hostname at `$HOME/workspace/<hostname>`.

### Using Docker Compose

Docker Compose provides an alternative way to manage YoloBox containers with persistent configuration.

#### Quick Start

```bash
# 1. Create your environment file
cp .env.example .env

# 2. Edit .env with your settings (optional, defaults work out of the box)
GITHUB_USERNAME=your_github_username
# CONTAINER_NAME=yolo-claudecode
# DOCKER_IMAGE=yoloimage
# HOST_PORT=22222

# 3. Start the container
docker compose up -d

# 4. Stop and remove the container
docker compose down
```

#### Available Commands

| Action | Command |
|--------|---------|
| Start container in background | `docker compose up -d` |
| Stop and remove container | `docker compose down` |
| Restart container | `docker compose restart` |
| View logs | `docker compose logs -f` |
| Stop without removing | `docker compose stop` |
| Start stopped container | `docker compose start` |

#### Environment Variables

Configure the container by creating a `.env` file or exporting environment variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `COMPOSE_PROJECT_NAME` | `yolo-claudecode` | Compose project name — **must be unique per box** to run multiple simultaneously |
| `CONTAINER_NAME` | `yolo-claudecode` | Container name and hostname |
| `DOCKER_IMAGE` | `yoloimage` | Docker image to use |
| `HOST_PORT` | `22222` | Host port for SSH access |
| `APP_PORT` | `4300` | Host port mapped to container port 3000, for an app you run in the box; bound to `127.0.0.1` only (from another machine use `ssh -L`) |
| `WORKSPACE_PATH` | `$HOME/workspace/$CONTAINER_NAME` (Windows: `%USERPROFILE%\workspace\$CONTAINER_NAME`) | Workspace mount path |
| `PI_SUBAGENTS_REPO` / `PI_SUBAGENTS_REF`, `PI_SEARXNG_REPO` / `PI_SEARXNG_REF` | the Dockerfile's | Where the pi extensions are cloned from at build — a fork, a branch, tag or commit |

> **On Windows, set `GITHUB_USERNAME` in `.env`.** Without it the image has no authorized SSH keys,
> so every login is refused (`Permission denied (publickey)`). Until it is set you can still open a
> shell with `docker exec -it -u yolo -w /workspace yolo-claudecode bash -l`.

#### Docker Compose vs Redeploy Script

**Use Docker Compose when you want:**
- Persistent configuration in `.env` file
- Standard docker compose workflow
- Easier service management
- Automatic restart on failure
- To add additional services later

**Use the redeploy script when you want:**
- Quick one-off deployments
- To pass parameters directly on command line
- To programmatically manage multiple containers

See [DOCKER_COMPOSE_USAGE.md](DOCKER_COMPOSE_USAGE.md) for more detailed documentation.

### Using WSL Containers on Windows (wslc)

On Windows, `yolobox-wslc.ps1` runs YoloBox with the built-in WSL container runtime
(`wslc`) instead of Docker Desktop. It builds from the same `Dockerfile` and passes the
same build arguments and environment variables as Docker Compose. Configuration lives in
`.env.wsl`.

#### Requirements

- WSL 2.9.3+ with WSL containers (`wsl --update`; check with `wslc --help`)
- Windows PowerShell 5.1 or PowerShell 7

#### Quick Start

```powershell
# 1. Create your environment file
Copy-Item .env.wsl.example .env.wsl

# 2. Edit .env.wsl (GITHUB_USERNAME, WORKSPACE_PATH, LLM_ENDPOINT, ...)

# 3. Build (if needed), start and connect
.\yolobox-wslc.ps1 -Connect
```

#### Available Commands

| Action | Command |
|--------|---------|
| Build image if missing, (re)create container | `.\yolobox-wslc.ps1` |
| Force image rebuild | `.\yolobox-wslc.ps1 -Build` |
| Deploy and SSH in (with the browser stack, also tunnels its view) | `.\yolobox-wslc.ps1 -Connect` |
| Stop and remove container (workspace kept) | `.\yolobox-wslc.ps1 -Down` |
| Use a different env file | `.\yolobox-wslc.ps1 -EnvFile .env.other` |
| Don't create or check `%USERPROFILE%\.wslconfig` | `.\yolobox-wslc.ps1 -SkipWslConfig` |
| View logs | `wslc container logs wsl-yolo-claudecode` |
| Shell without SSH | `wslc exec -it wsl-yolo-claudecode su - yolo` |

#### Environment Variables

Same as Docker Compose (including `LLM_*`, `SEARXNG_URL`, `CLAUDE_*` and the `PI_*` build
args), with these WSL-specific defaults:

| Variable | Default | Description |
|----------|---------|-------------|
| `CONTAINER_NAME` | `wsl-yolo-claudecode` | Container name and hostname |
| `DOCKER_IMAGE` | `wsl-yoloimage` | Image name (wslc has its own image store, separate from Docker) |
| `HOST_PORT` | `33333` | Host port for SSH access |
| `APP_PORT` | `4444` | Host port mapped to container port 3000 |
| `WORKSPACE_PATH` | `%USERPROFILE%\workspace\<CONTAINER_NAME>` | Windows path mounted at `/workspace` |
| `BROWSER_PORT` | `6080` | With the browser stack, the local port `-Connect` tunnels to the box's browser view |

The ports differ from the Docker defaults, so a Docker box and a WSL box can run at the same
time. `host.docker.internal` in any value is rewritten to `host.wslc.internal`. If both boxes
use the same `WORKSPACE_PATH`, they share `/workspace/.home`, which holds the agent logins and
sessions.

#### Connecting from a WSL Distro

wslc publishes ports on Windows' `127.0.0.1`. With default NAT networking, `localhost` inside
a WSL distro (e.g. Ubuntu) is not Windows. On first run, the script creates
`%USERPROFILE%\.wslconfig` with `networkingMode=mirrored`, only if the file doesn't exist, and
offers to run `wsl --shutdown`. After that, `ssh -p 33333 yolo@localhost` works from the distro
too. Without mirrored mode, connect from PowerShell: `ssh -p 33333 yolo@127.0.0.1`.

#### Differences from Docker Compose

- No restart policy: run the script again after a reboot or `wsl --shutdown`
- The first build downloads everything again (images are not shared with Docker)
- Windows only

#### When wslc has no network

WSL's container network can go down on the host while Windows itself stays online (seen with WSL 3.0.5 and
`networkingMode=mirrored`). Then `.\yolobox-wslc.ps1 -Build` fails on Docker Hub with
`network is unreachable`, and a starting box logs `Failed to connect to github.com port 443` followed by
`entrypoint: warning - lifecycle skills not updated`. The box itself still starts and works offline.

- Check it with `wslc pull busybox`. If that fails with `network is unreachable` too, the problem is WSL's
  network, not yolobox.
- `wsl --shutdown` did not bring it back; a Windows restart did, when it was seen.
- Then fetch the skills inside the box with `lifecycle-skills-update`, or run the script again.

### Connect via SSH

```bash
ssh -p 22222 yolo@localhost
```

With WSL containers, use port `33333` (or your `HOST_PORT` from `.env.wsl`).

A box needs a moment after it starts: the SSH server starts last, after the box has set itself up
(refreshing pi, fetching the lifecycle skills), which can take half a minute or more on a first start.
Until then the port accepts a connection and drops it, and `ssh` says
`kex_exchange_identification: read: Connection aborted` (with Docker Desktop:
`Connection closed by ::1 port 22222`). Wait and try again; `docker compose logs -f`
shows the start-up. `.\yolobox-wslc.ps1 -Connect` waits for the SSH server by itself (up to 3 minutes)
and does not connect if it does not answer.

The box's SSH host key belongs to its workspace, so rebuilding the image or recreating the container
keeps it, and `ssh` connects without a warning. A box on a new workspace has a new key. So does the
first start after upgrading to a yolobox version with this behaviour (2026-12-05), because older images
carried their own keys. Then `ssh` stops with `REMOTE HOST IDENTIFICATION HAS CHANGED!`; if you expected
the change, remove the old entry, for example `ssh-keygen -R "[localhost]:22222"`, and connect again. At
any other time, find out why the key changed before you accept it.

#### Windows line endings

A Windows clone checked out before the repository had its `.gitattributes` can hold files with
Windows line endings that git reports as unchanged. The image build removes them from everything it
ships and names each file in the build log (`yolobox-strip-crlf: removed Windows line endings from …`),
and a box start does the same for the workspace copies of `.tmux.conf` and `.bash_history` that an
earlier image left there. If you see those lines, fix the clone: check out again each named file that
has no local changes, for example `rm home/yolo/.tmux.conf && git checkout -- home/yolo/.tmux.conf`.

### Run Claude in Yolo Mode

Once connected to the container:

```bash
cd /workspace
claude --dangerously-skip-permissions
```

This allows Claude to execute commands without confirmation prompts, safely contained within the sandbox.

## pi-coding-agent (optional)

[`@earendil-works/pi-coding-agent`](https://www.npmjs.com/package/@earendil-works/pi-coding-agent) is installed globally by default (the project migrated from the now-deprecated `@mariozechner/pi-coding-agent`; see [earendil-works/pi](https://github.com/earendil-works/pi))

### Enabling / disabling

Controlled by the `INSTALL_PI` build arg (default `true`). Set in `.env`:

```bash
INSTALL_PI=false    # skip npm install, skip patch, skip models.json rendering
```

Then rebuild: `docker compose up -d --build` (with WSL containers: `.\yolobox-wslc.ps1 -Build`).

### Configuring Models (Simplified)

The container auto-discovers available models from your LLM server at startup.

**Just set one environment variable:**

```bash
LLM_ENDPOINT=http://127.0.0.1:8001
# or
LLM_ENDPOINT=http://host.docker.internal:11434  # Ollama on host
```

The entrypoint script will:
1. Fetch available models from `{LLM_ENDPOINT}/v1/models`
2. Generate a `work` provider in `~/.pi/agent/models.json` with all discovered models
3. Set its `api` (transport) from `LLM_API` (default `openai-completions`)

**Example `.env`:**

```bash
LLM_ENDPOINT=http://127.0.0.1:8001
# LLM_API=openai-completions            # default; use for OpenAI-compatible servers
# LLM_API=anthropic-no-timeout          # slow Anthropic-Messages endpoint (see below)
```

That's it! After `docker compose up -d`, connect and run:

```bash
ssh -p 22222 yolo@localhost
pi
/model  # Select from auto-discovered models
```

**No LLM_ENDPOINT?** A default placeholder config is created that you can edit manually inside the container.

### anthropic-no-timeout Extension (optional)

`anthropic-no-timeout` is a custom pi **api** (transport), not a provider — it speaks the
Anthropic Messages protocol with undici body/headers timeouts disabled, so a large model on
slow hardware won't trip `UND_ERR_BODY_TIMEOUT` mid-stream. Because pi keys stream handlers by
`api`, any provider can opt in per-endpoint. This lets you mix a fast and a slow backend:

```json
{
  "providers": {
    "work": { "baseUrl": "http://fast:8001",  "api": "openai-completions",   "apiKey": "…", "models": [ … ] },
    "home": { "baseUrl": "http://slow:8001",   "api": "anthropic-no-timeout", "apiKey": "…", "models": [ … ] }
  }
}
```

The target of an `anthropic-no-timeout` model must be **Anthropic Messages-compatible**
(`POST /v1/messages`); OpenAI-compatible servers should use the built-in `openai-completions`.
For a single auto-discovered endpoint, set `LLM_API=anthropic-no-timeout` instead of editing JSON.
Requires `INSTALL_PI=true` (the extension ships in `home/yolo/.pi/agent/extensions/`).

### Manual Configuration (Advanced)

If you need manual control, leave `LLM_ENDPOINT` empty and edit `~/.pi/agent/models.json` inside the container:

```bash
ssh -p 22222 yolo@localhost
vim ~/.pi/agent/models.json
```

See [models.json format](#modelsjson-format) below for the schema.

### Running inside the container

```bash
ssh -p 22222 yolo@localhost
cat ~/.pi/agent/models.json    # view auto-discovered models
cd /workspace
pi                              # launch pi-coding-agent
/model                          # select a model
```

## pi-subagents Extension (optional)

[pi-subagents](https://github.com/MirecX/pi-subagents) registers a `subagent` tool that
dispatches isolated `pi` subprocesses (agents: `scout`, `researcher`, `worker`). It is
**installed from its own repo at build time** (not vendored) — yolobox only owns the
box-specific config generated at runtime. Requires `INSTALL_PI=true`.

Point the build at a fork or pin a version with build args:

```bash
docker build \
  --build-arg PI_SUBAGENTS_REPO=https://github.com/MirecX/pi-subagents \
  --build-arg PI_SUBAGENTS_REF=main \    # branch, tag, or commit SHA
  -t yoloimage .
```

Because subagents run as isolated `pi` processes (spawned with `--no-extensions`), they need
to be told which local model to use and which provider extension to load. The entrypoint
generates `~/.pi/agent/extensions/pi-subagents/config.json` from the same discovery used for
`models.json`:

```json
{
  "maxConcurrency": 4,
  "modelOverride": "work/<discovered-model>",
  "extraExtensions": ["anthropic-no-timeout"]   // only when LLM_API=anthropic-no-timeout
}
```

- `modelOverride` forces every agent onto the box's local model (ignoring the cloud models in
  each agent's frontmatter).
- `extraExtensions` re-adds provider/api extensions into the subagent process so a model on a
  custom api (e.g. `anthropic-no-timeout`) can resolve its provider.

The `researcher`/`worker` agents use `web_search` and `web_fetch`, which are provided by the
pi-searxng extension (below); the entrypoint points pi-subagents' `toolExtensions` at it
automatically. `scout` (read/grep/find/ls) needs no web tools.

## Web search & fetch (pi-searxng extension)

Web tools come from [pi-searxng](https://github.com/MirecX/pi-searxng) (forked and extended
with a `web_fetch` tool), cloned and built at image build (build args `PI_SEARXNG_REPO`/`REF`;
requires `INSTALL_PI=true`). It registers:

- **`web_search`** — queries a [SearXNG](https://github.com/searxng/searxng) instance
- **`web_fetch`** — fetches a page/PDF and extracts clean Markdown (Readability + Turndown,
  `unpdf` for PDFs, optional Jina Reader fallback)

**SearXNG is a shared, external service** — run **one** instance and point every box at it via
`SEARXNG_URL` (no SearXNG is bundled per box). Port **9369** by convention:

```bash
# .env
SEARXNG_URL=http://searxng.lan:9369        # your shared SearXNG on the LAN
```

`web_search` needs a reachable SearXNG; `web_fetch` works with no extra service. Everything
(endpoint, timeouts, size caps, Jina fallback) is configurable — see the
[pi-searxng README](https://github.com/MirecX/pi-searxng).

## Using Claude Code with a Local LLM (optional)

By default Claude Code talks to the hosted Anthropic API. To point it at a local
Anthropic Messages-compatible endpoint instead, set `CLAUDE_LOCAL_LLM=true`. On startup the
entrypoint generates `~/.claude/settings.json` with the right `ANTHROPIC_*` environment:

```bash
# .env
CLAUDE_LOCAL_LLM=true
# Base URL and token default to LLM_ENDPOINT / LLM_API_KEY (shared with pi).
# Override only if Claude Code should use a different endpoint:
# CLAUDE_BASE_URL=http://127.0.0.1:8001    # must NOT include /v1
# CLAUDE_AUTH_TOKEN=sk-...
# CLAUDE_MODEL=my-model                     # if unset, auto-discovered from {base}/v1/models
```

The generated `settings.json` sets `ANTHROPIC_BASE_URL`, `ANTHROPIC_AUTH_TOKEN`, and points
every model slot (`ANTHROPIC_MODEL`, `..._SMALL_FAST_MODEL`, `..._DEFAULT_{OPUS,SONNET,HAIKU}_MODEL`)
at the resolved model. The file is written `0600` and owned by the container user (it holds the
token). Leave `CLAUDE_LOCAL_LLM` unset/`false` to keep Claude Code on the hosted API.

> The target endpoint must speak the **Anthropic Messages** protocol (`POST /v1/messages`).
> This is the same requirement as the `anthropic-no-timeout` pi transport; a litellm proxy in
> front of an OpenAI-compatible server satisfies it.

## Browser stack (optional)

Build with `INSTALL_BROWSER=true` to put a browser in the box that agents can drive and you can watch:
Playwright's Chromium (Ubuntu's own `chromium` package is a snap and does not run in a container), a
virtual display (Xvfb), a VNC server and noVNC to view it in your web browser. It adds about **1 GB**
to the image (measured: the step is 990 MB, Chromium itself 419 MB), so it is off by default.

```bash
# .env (or .env.wsl), then rebuild. PLAYWRIGHT_VERSION picks the Playwright release whose Chromium is installed.
INSTALL_BROWSER=true
# PLAYWRIGHT_VERSION=1.65.1
```

Nothing starts with the container. In the box, start and stop the browser with:

```bash
browser-start     # display, VNC, noVNC on 127.0.0.1:6080, Chromium with DevTools on 127.0.0.1:9222
browser-stop
```

Everything listens on `127.0.0.1` inside the box only, and no launcher publishes ports 6080 (noVNC)
or 9222 (DevTools). You watch the browser through your SSH connection instead: `-L` forwards a port on
your PC to the box's noVNC.

```bash
ssh -p 22222 -L 6080:localhost:6080 yolo@localhost
# then open http://localhost:6080/vnc.html?autoconnect=true&resize=scale
```

`.\yolobox-wslc.ps1 -Connect` adds the `-L` by itself for a box built with the browser stack, using
local port `BROWSER_PORT` (default 6080; give two boxes side by side different ones).

**A box on a remote server** works the same, because the SSH session ends inside the box: replace
`localhost` with the server and the port with the one it publishes for SSH. Your PC still opens
`http://localhost:6080/…`.

```bash
ssh -p 22222 -L 6080:localhost:6080 yolo@build-server.example
# through a jump host that is the only machine you can reach:
ssh -J you@jump.example -p 22222 -L 6080:localhost:6080 yolo@build-server.example
```

To keep it in your SSH config (`~/.ssh/config`, on Windows `%USERPROFILE%\.ssh\config`), so that
`ssh yolobox` always opens the tunnel:

```
Host yolobox
    HostName build-server.example
    Port 22222
    User yolo
    LocalForward 6080 localhost:6080
    # ProxyJump you@jump.example
```

If local port 6080 is taken, pick another on the left side (`-L 6081:localhost:6080`) and open that
port instead.

**Agents use it through MCP tools.** With the browser stack, the box registers two MCP servers for
Claude Code (`~/.claude.json`) and pi (`~/.pi/agent/mcp.json`): `playwright` (Playwright MCP — flows,
forms) and `chrome-devtools` (Chrome DevTools MCP — console, network, performance), both attached to the
same Chromium. Agents start them with every session, but the browser itself only starts on the first
browser tool call, so an unused session costs no browser memory (an idle browser is about 0.5 GB). A
`box-browser` skill tells the agent the browser exists and to give you the `ssh -L` line so you can
watch. Chrome DevTools MCP runs with Google usage statistics and CrUX lookups turned off. A box rebuilt
without the browser stack removes these two registrations and the skill again.

You can click and type in that view to take over at any time. The browser profile (logins, cookies)
is kept in `/workspace/.home/browser-profile`. Chromium runs with `--no-sandbox`, which a container
needs; the box itself is the sandbox.

## Project-lifecycle skills (optional)

Set `LIFECYCLE_SKILLS=true` to give Claude Code and pi the
[project-lifecycle skills](https://github.com/birko/project-lifecycle-skills) (feature, task, spec and
review workflow). On start the box clones the repository into `/workspace/.home/project-lifecycle-skills`
(later starts update it) and runs its installers, which link the skills into `~/.claude/skills` and
`~/.pi/agent/skills`. Off by default; nothing is fetched unless you turn it on.

```bash
# .env (or .env.wsl)
LIFECYCLE_SKILLS=true
# LIFECYCLE_SKILLS_REPO=https://github.com/<you>/project-lifecycle-skills   # a fork, or a path in the box
# LIFECYCLE_SKILLS_REF=v1.2.0                                               # branch, tag or commit
```

If the fetch fails (no network, a wrong repository or ref), the box still starts and the log says
so. Retry from inside the box at any time with:

```bash
lifecycle-skills-update
```

To retry with a different repository or ref without restarting, edit
`/etc/yolobox/lifecycle-skills.env` (`sudo`) first; the command reads that file before its
environment. It never asks for credentials: a private or missing repository fails with a message.

pi ships its own skills named `grill-me`, `tdd` and `code-review`. With `LIFECYCLE_SKILLS=true` the
lifecycle versions replace them in pi too: the first run moves pi's own copies to
`~/.pi/agent/skills-disabled/` (set aside, not deleted) and links the lifecycle ones in their place.

Turning the option off later stops the updates but leaves the links in place. To go back to pi's own
versions, remove the links and move the folders back:

```bash
cd ~/.pi/agent
for s in skills-disabled/*/; do n=$(basename "$s"); rm -f "skills/$n"; mv "$s" "skills/$n"; done
```

## SSH Security Notes

- SSH password authentication is disabled
- Root login is disabled
- Only the specified user is allowed to connect
- Public key authentication is required
- The user has passwordless sudo access inside the container
- The SSH host keys are made by the box on its first start and kept in `/workspace/.ssh-host-keys/`
  (readable by root only); the image carries none. Deleting that folder gives the box a new identity

## Exposed Ports

- **22**: SSH server (host `22222` with Docker Compose, `33333` with WSL containers)
- **3000**: Application port (host `4300` with Docker Compose, `4444` with WSL containers)
- The browser stack's noVNC (6080) and DevTools (9222) are not published; reach the view through `ssh -L` (see [Browser stack](#browser-stack-optional))

## Changelog

### 2026-12-28

- **Local files under `home/yolo/` stay out of the image.** Files git ignores there (`.claude/`, `.claude.json`, `.gitconfig`, `.config`, extension `node_modules/`) were still copied into the image if present, and they can hold logins. The build now leaves them out.
- **Troubleshooting for wslc without network.** When WSL's container network is down on the host, wslc builds and a starting box cannot reach the internet; the README now says how to recognise it and how to recover. See [When wslc has no network](#when-wslc-has-no-network).

### 2026-12-06

- **Windows line endings no longer break a box.** An image built from an older Windows clone could ship files with Windows line endings, so `deepseek_override` failed with `python3\r: No such file or directory` and tmux rejected `.tmux.conf`. The build now removes them from every file it ships and names each one, and a box start repairs the workspace copies of `.tmux.conf` and `.bash_history`. See [Windows line endings](#windows-line-endings).
- **Optional extra tools (`INSTALL_EXTRAS`).** Build with `INSTALL_EXTRAS=false` to leave out `mc`, `expect`, `sshpass`, `screen` and `libxml2-utils` (about 30 MB). On by default, so existing boxes are unchanged. Compose and `yolobox-wslc.ps1` pass it from `.env` / `.env.wsl`.
- **About 200 MB smaller image (2.62 GB → 2.42 GB).** System packages are installed without their optional extras, which drops systemd, dbus and PackageKit, none of which a box runs. The unused `software-properties-common` is gone; `python3` (for `deepseek_override`) and `less`, `file`, `patch`, `xxd`, `bzip2` and `xz-utils` are now installed by name. The .NET SDK no longer brings its Native AOT pack, which could not work in the box anyway (no `clang`).
- **Optional .NET SDK (`INSTALL_DOTNET`).** Build with `INSTALL_DOTNET=false` to leave the .NET 10 SDK out of the image, about 650 MB smaller (2.62 GB → 1.74 GB). On by default, so existing boxes are unchanged. Compose and `yolobox-wslc.ps1` pass it from `.env` / `.env.wsl`.

### 2026-12-05

- **About 210 MB smaller image.** The web-search extension (pi-searxng) now keeps only what it needs to run: no TypeScript, no development packages, and no second copy of pi, which npm used to install inside it. `web_search` and `web_fetch` work as before.
- **Smaller build context.** A `.dockerignore` keeps the git history, docs, tasks, tests and local `.env` files out of what is sent to the image build. The image itself is unchanged.
- **`anthropic-no-timeout` works in one-shot pi and in subagents.** With pi 1.8, a model on the `anthropic-no-timeout` api failed with `No API provider registered for api: anthropic-no-timeout` in `pi -p` and in pi-subagents' child processes, so subagents could not use a slow Anthropic-Messages endpoint. The extension now registers the transport where pi looks it up.
- **The SSH host key survives rebuilds.** The box makes its host keys on the first start and keeps them in the workspace, so rebuilding the image or recreating the container no longer brings `REMOTE HOST IDENTIFICATION HAS CHANGED!`. The key changes once, on the first start after this update. `yolobox-wslc.ps1` no longer deletes the `known_hosts` entry on every start.
- **`yolobox-wslc.ps1 -Connect` waits for the SSH server.** It used to connect as soon as the port opened, while the box was still starting, and `ssh` failed with `Connection aborted`. It now waits up to 3 minutes for the SSH server's greeting and does not connect when none comes. The README explains the error for Compose too.

### 2026-12-04

- **Browser view through SSH, documented.** `.\yolobox-wslc.ps1 -Connect` now also tunnels the browser view (local port `BROWSER_PORT`, default 6080) for a box built with the browser stack. The README shows how to watch a box on a remote server, through a jump host, and with a `LocalForward` in `~/.ssh/config`.

### 2026-12-03

- **Browser tools for agents.** With the browser stack, Claude Code and pi get two MCP servers — Playwright MCP 0.0.86 and Chrome DevTools MCP 1.13.0 (build args `PLAYWRIGHT_MCP_VERSION`, `CHROME_DEVTOOLS_MCP_VERSION`) — attached to the box's Chromium, plus a `box-browser` skill. The browser starts on the first browser tool call, not with every agent session. Chrome DevTools MCP's usage statistics and CrUX lookups are off. Adds 38 MB to a browser build; nothing to a default one.
- **`browser-start` / `browser-stop`.** With the browser stack built in, `browser-start` runs the virtual display, VNC, noVNC on `127.0.0.1:6080` and Chromium with its DevTools endpoint on `127.0.0.1:9222`, all bound to localhost; you watch it through `ssh -L 6080:localhost:6080`. The profile persists in `/workspace/.home/browser-profile`. CI now also builds and tests the browser image.
- **Fast starts again after a rebuild.** The pi extensions now stay in the image (`/opt/yolobox/pi-extensions`) and the persisted `~/.pi/agent/extensions/` holds only links to them, so a rebuilt image's extensions are live without copying ~230 MB into the workspace. On a workspace in a Windows folder that copy took about 35 minutes per rebuild; a start now takes seconds. The first start after updating replaces the old copied extension folders with links once.
- **Optional browser stack (`INSTALL_BROWSER`).** Building with `INSTALL_BROWSER=true` adds Playwright's Chromium (`PLAYWRIGHT_VERSION`, default 1.65.1), Xvfb, x11vnc and noVNC, about 1 GB. Off by default; nothing starts with the container yet. See [Browser stack](#browser-stack-optional).

### 2026-12-02

- **Docker Compose now matches the README and the WSL launcher.** Compose publishes the application port 3000 on `127.0.0.1:APP_PORT` (default `4300`; localhost only), passes the `PI_SUBAGENTS_*` / `PI_SEARXNG_*` build args from `.env`, and on Windows defaults the workspace to `%USERPROFILE%\workspace\<container>` — before, with no `HOME` in PowerShell, it was a folder inside Docker Desktop's VM that Windows could not see. **A Windows box started without `WORKSPACE_PATH` therefore gets a new, empty workspace folder**; to keep the old one, copy it out first (PowerShell: `docker run --rm -v /workspace/<container>:/old -v "$env:USERPROFILE\workspace\<container>:/new" alpine cp -a /old/. /new/`). `yolobox-wslc.ps1` now passes `HOST_UID` / `HOST_GID` as build args like Compose.
- **Subagents keep a real model when the LLM server is down at start.** If the box starts while `LLM_ENDPOINT` is unreachable (or unset), the pi-subagents config now names the first model in the existing `models.json` instead of a non-existent `work/default`, so subagents keep working with the models discovered on an earlier start.
- **pi uses the lifecycle versions of `grill-me`, `tdd` and `code-review`.** With `LIFECYCLE_SKILLS=true`, pi's own skills of those names are moved to `~/.pi/agent/skills-disabled/` and the lifecycle versions linked in their place, so Claude Code and pi run the same workflow and the start no longer warns about them. See [Project-lifecycle skills](#project-lifecycle-skills-optional) for going back.
- **Optional project-lifecycle skills (`LIFECYCLE_SKILLS`).** When `LIFECYCLE_SKILLS=true`, the box clones (first start) or updates (later starts) the lifecycle skills repository into `/workspace/.home` and links its skills for Claude Code and pi; `LIFECYCLE_SKILLS_REPO` / `LIFECYCLE_SKILLS_REF` select a fork or a fixed version. A failed fetch never stops the box; `lifecycle-skills-update` retries. Off by default. See [Project-lifecycle skills](#project-lifecycle-skills-optional).
- **A rebuilt image now updates `~/.pi` in an existing workspace.** `~/.pi` is persisted under `/workspace/.home`, so until now a container from a newer image kept the extensions and shipped pi skills the *first* image put there. On a new container the entrypoint now copies the image's `~/.pi/agent/extensions/*` and `~/.pi/agent/skills/*` into the workspace, keeps each extension's generated `config.json`, and removes items an earlier image shipped that this one no longer does (tracked in `~/.pi/.yolobox-shipped`). Everything else in `~/.pi` — `models.json`, sessions, logins, your own skills, symlinked skills — is left alone. An edited shipped skill is replaced by the image's version: keep customizations in a skill with its own name. Recreating from the same image copies nothing.
- **Smaller image: npm caches are no longer kept.** The global pi install and the two extension installs now clean npm's cache in the same build step, so `/root/.npm` and `~/.npm` no longer ship in the image. The default image shrinks by about 227 MB (summed layer sizes); nothing the box does changes.

### 2026-10-29

- **Added WSL containers support for Windows (`yolobox-wslc.ps1`).** Runs YoloBox on the built-in `wslc` runtime without Docker Desktop, using the same `Dockerfile`, build args and env vars, configured via `.env.wsl` (template: `.env.wsl.example`). Defaults to SSH `33333` and app port `4444` so it can run alongside a Docker box, rewrites `host.docker.internal` to `host.wslc.internal`, and on first run creates `.wslconfig` with mirrored networking so SSH works from WSL distros. See [Using WSL Containers on Windows](#using-wsl-containers-on-windows-wslc).

### 2026-07-02

- **Migrated pi to `@earendil-works/pi-coding-agent`.** The `@mariozechner/pi-coding-agent` package is deprecated; the project moved to the `@earendil-works` org ([earendil-works/pi](https://github.com/earendil-works/pi)). Updated the Docker install, the extension imports, and docs.
- **Node bumped to 22.** New pi requires Node `>=22.19.0`; the image now pins the NodeSource major (`setup_${NODE_VERSION}.x`) instead of tracking a drifting LTS.
- **`anthropic-no-timeout` is now a custom `api` (transport), not a provider.** pi keys stream handlers by `api`, so any provider can opt in per-endpoint via `"api": "anthropic-no-timeout"` while keeping its own `baseUrl`/`apiKey` (e.g. `work` → `openai-completions`, `home` → `anthropic-no-timeout`). Added the `LLM_API` env var (default `openai-completions`) to select the generated provider's transport without editing `models.json`.
- **Fixed `models.json` permission bug.** `~/.pi` is a symlink into the persisted `/workspace/.home`, and `chown -R` doesn't traverse a symlinked argument — so the root-written `models.json` stayed `root:root 600` and `pi` (as the container user) got `EACCES`. The entrypoint now chowns the real target. (Affected both transports since the home-persistence feature landed.)
- **Extension hardened against non-conforming proxies.** Switched from the SDK's strict `messages.stream()` accumulator to the raw `messages.create({stream:true})` iterator, so endpoints that violate Anthropic event ordering (e.g. litellm emitting a duplicate `message_start`) no longer fail with "Unexpected event order." Also set `maxTokens` on auto-discovered models (the no-timeout transport derives `max_tokens` from it).
- **Claude Code + local LLM.** Added `CLAUDE_LOCAL_LLM` (gate) — when `true`, the entrypoint generates `~/.claude/settings.json` pointing Claude Code at a local Anthropic Messages endpoint. Base URL/token default to `LLM_ENDPOINT`/`LLM_API_KEY` (override with `CLAUDE_BASE_URL`/`CLAUDE_AUTH_TOKEN`); the model is taken from `CLAUDE_MODEL` or auto-discovered. See [Using Claude Code with a Local LLM](#using-claude-code-with-a-local-llm-optional).
- **Added the pi-subagents extension.** Installed from [its repo](https://github.com/MirecX/pi-subagents) at build time (build args `PI_SUBAGENTS_REPO`/`PI_SUBAGENTS_REF`), not vendored. The entrypoint generates its `config.json` (`modelOverride`, `extraExtensions`, `toolExtensions`) from the discovered model + transport so subagents run on the local LLM. See [pi-subagents Extension](#pi-subagents-extension-optional).
- **Added web search & fetch via [pi-searxng](https://github.com/MirecX/pi-searxng)** (forked + extended with a `web_fetch` tool: Readability/Turndown/PDF/Jina). Cloned and built at image build (`PI_SEARXNG_REPO`/`PI_SEARXNG_REF`). SearXNG is a **shared external instance** pointed at via `SEARXNG_URL` (port `9369` by convention) — one instance serves many boxes. pi-subagents' `researcher`/`worker` are wired to these tools automatically. See [Web search & fetch](#web-search--fetch-pi-searxng-extension).
