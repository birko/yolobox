# Tests

Runner: **[bats-core](https://github.com/bats-core/bats-core) 1.13** (the version the suite is tested with; it uses
`BATS_ROOT_PID`). The repo has no package manager for its shell and Docker code, so the runner is
fetched rather than pinned in a manifest. With Node.js present, nothing needs installing — this is
what CI does:

```bash
npx --yes bats@1.13.0 tests/
```

Or install it: `brew install bats-core` (macOS), or bats-core from its releases on Linux (Ubuntu's
`bats` package is older; check it provides `BATS_ROOT_PID`).

Run the suite from the repo root:

```bash
bats tests/
```

Test files are `tests/*.bats`. The surfaces worth covering are the image (`Dockerfile`: tools present,
build args honoured), the container start (`entrypoint.sh`: UID/GID remap, `/workspace/.home`
persistence, generated config) and the launchers (`yolobox-redeploy.sh`, `yolobox-wslc.ps1`).
Container-level tests need Docker on the machine running them.

Tests run Docker containers from an image built from this repo, `yoloimage` by default; set
`YOLOBOX_IMAGE=<tag>` to test another. On Windows they run from Git Bash with `npx bats tests/`.

| File | Covers |
|---|---|
| `pi-refresh.bats` | a rebuilt image's shipped skills reach an existing workspace without touching user state; extensions are links into the image (old copies migrated), never copied |
| `lifecycle-skills.bats` | `LIFECYCLE_SKILLS`: off by default, clone then update, ref pinning, a failed fetch that does not stop the box, the `lifecycle-skills-update` retry, and pi using the lifecycle version of a skill it ships itself (against a fake skills repo, no network) |
| `subagent-model.bats` | the pi-subagents model override: placeholder on a fresh workspace, the discovered model (fake `/v1/models` server in a sidecar container), and the existing `models.json` when the server is gone |
| `anthropic-no-timeout.bats` | a model on the `anthropic-no-timeout` api answers in one-shot `pi -p` and in a pi-subagents-shaped child process (stand-in Anthropic Messages server, no network) |
| `pi-web-tools.bats` | pi's `web_fetch` and `internet_search` answer through a stand-in model, page and SearXNG (no network); the pi-searxng extension carries no TypeScript and no second copy of pi |
| `ssh-host-keys.bats` | SSH host keys: none in the image, generated into the workspace (root-only) on first start, the same key after a rebuild, a different one for a new workspace, a missing key type filled in, sshd serving the workspace's key |
| `crlf.bats` | Windows line endings: `yolobox-strip-crlf` strips them in place (owner, mode and binary files kept) and names each file, the image ships none, a start repairs the workspace copies of `.tmux.conf` and `.bash_history` and logs it, a clean start says nothing |
| `box-tools.bats` | the toolset with system packages installed without recommends: `deepseek_override` runs on `python3`, git clones and curl verifies certificates over HTTPS (needs internet), the documented and everyday tools are present (the extras are in `extras.bats`), `software-properties-common` and systemd are not |
| `dotnet.bats` | `INSTALL_DOTNET`: the .NET 10 SDK is present for the box user by default and absent when built with `INSTALL_DOTNET=false`. Adapts to the image: test a build without it with `YOLOBOX_IMAGE=<tag>` |
| `extras.bats` | `INSTALL_EXTRAS`: `mc`, `expect`, `sshpass`, `screen` and `xmllint` are present by default and absent when built with `INSTALL_EXTRAS=false`. Adapts to the image: test a build without them with `YOLOBOX_IMAGE=<tag>` |
| `image-size.bats` | what the build would not notice coming undone: the build context leaves out `.git`, local settings (`.env`, `.env.*`, `.claude/`), the lifecycle folders and the local files `.gitignore` hides under `home/yolo/` (the `.dockerignore`), and the image carries no npm download cache |
| `browser-stack.bats` | `INSTALL_BROWSER`: nothing installed by default; when built in, Chromium renders a page as the box user and the display/VNC/noVNC pieces are present. Adapts to the image: test a browser build with `YOLOBOX_IMAGE=<tag>` |
| `browser-run.bats` | `browser-start` / `browser-stop` in a running box: noVNC and DevTools answer, listeners on 127.0.0.1 only, no second set, profile in the workspace, nothing left after stop. Needs a browser build (`YOLOBOX_IMAGE=<tag>`); CI's `browser-build` job runs it |
| `browser-mcp.bats` | browser MCP servers registered for Claude Code and pi, the `box-browser` skill linked, no browser until the first tool call, Playwright navigates and Chrome DevTools sees the same page. Needs a browser build; CI's `browser-build` job runs it |
