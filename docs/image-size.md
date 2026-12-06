# Image size

Measured sizes of the yolobox image, and the effect of every change made to shrink it
(FEATURE-003, EPIC-003). Each size task adds a row to the change log at the bottom.

## Baseline — 2026-12-02

- **Commit:** `1696e40` (Dockerfile unchanged from upstream `ab727bc`)
- **Build:** `docker build --no-cache`, Docker 29.10.1, linux/amd64, build args at their defaults except where stated
- **Size:** `docker image inspect -f '{{.Size}}'`, in decimal MB/GB as Docker prints them

| Build | Size | Build time (no cache) |
|---|---|---|
| default (`INSTALL_PI=true`) | **3.15 GB** (3,145,487,926 B) | 6 min 6 s |
| `INSTALL_PI=false` | **2.35 GB** (2,354,458,755 B) | 3 min 13 s |

pi and its extensions therefore cost **791 MB**.

### Per step (default build)

From `docker history`; steps under 1 MB are grouped.

| Dockerfile step | Size |
|---|---|
| `ubuntu:24.04` base | 87.6 MB |
| apt: toolset (`curl vim mc … gettext-base`) | 366 MB |
| Node.js 22 from nodejs.org | 211 MB |
| `npm install -g @earendil-works/pi-coding-agent` (`INSTALL_PI`) | 277 MB |
| .NET 10 SDK | 647 MB |
| `anthropic-no-timeout` extension `npm install` + `chown -R ~/.pi` (`INSTALL_PI`) | 15 MB |
| pi-searxng clone, `npm install`, `npm run build` (`INSTALL_PI`) | 355 MB |
| Claude Code CLI install | 417 MB |
| everything else (user, SSH hardening, `COPY home/yolo/`, pi-subagents clone, GitHub keys, bashrc, deepseek_override, TPM, entrypoint) | ~1.4 MB |

### Where the space actually goes, inside the image

| Path | Size | Notes |
|---|---|---|
| `/usr/lib/dotnet` | 604 MB | .NET SDK |
| `/home/yolo/.local/share/claude/versions/2.1.334` | 398 MB | the Claude Code binary; one version only |
| `/usr/local/lib/node_modules/@earendil-works` | 170 MB | pi |
| `/home/yolo/.pi/agent/extensions/pi-searxng/node_modules` | 218 MB | of which TypeScript 23 MB, `@types` 2.5 MB |
| `/home/yolo/.npm` | 121 MB | npm cache left by the pi-searxng and extension installs |
| `/root/.npm` | 97 MB | npm cache left by the global pi install |
| `/home/yolo/.pi/agent/extensions/anthropic-no-timeout` | 11 MB | |
| files under `/home/yolo` not owned by `yolo` | none | |

## Estimates vs. measured (FEATURE-003)

| Decision | What | Estimated | Measured | How measured |
|---|---|---|---|---|
| D2 | build context sent to Docker (`.dockerignore`) | build speed only | context is 0.72 MB, of which `.git` 0.35 MB and `docs/`+`tasks/` 0.11 MB; image size unaffected. Its value is keeping a local `.env` out of the context, not speed | `du -sb` of the working tree |
| D2 | duplicated files from `chown -R` in separate layers | 100–300 MB | **~0.3 MB** — files are already created by the right user (clones run via `su`), so the re-owning layers copy almost nothing | layer sizes; no non-`yolo` file in the home |
| D2 | pi-searxng build tools and dev dependencies | 50–100 MB | **~31 MB** (218 MB → 187 MB with `npm install --omit=dev`) | reinstall with `--omit=dev` in the built image |
| D2 | npm caches | 50+ MB | **218 MB** (121 MB + 97 MB) | `du` of `~/.npm` and `/root/.npm` |
| D3 | .NET 10 SDK | 700+ MB | **647 MB** layer (604 MB on disk) | layer size |
| D4 | apt without recommends, drop `software-properties-common`, add `python3` | 100–200 MB | **~91 MiB** installed size (343 → 252 MiB); recommends alone 26 MiB, `software-properties-common` and its Python stack 73 MiB, `python3` added back 9 MiB | `apt-get install -s` in `ubuntu:24.04`, summing `Installed-Size` (KiB) |
| D5 | `mc expect sshpass screen libxml2-utils` | 20–50 MB | **~25 MiB** (16 MiB without recommends) | marginal `Installed-Size` (KiB) over the rest of the package list |

Units: Docker's sizes (all other rows) are decimal MB/GB; dpkg's `Installed-Size` is KiB, so the two
apt rows are in MiB (1 MiB ≈ 1.05 MB). Installed size is close to, not equal to, the layer size.

Not covered by any decision: the Claude Code binary (398 MB) and pi itself (170 MB) are the
product and stay.

## Change log

Each size task appends one row: the change, the default-build size before and after, and the saving.

The two totals measure different things: `docker image inspect` reports the image store's size, the
per-layer figures come from `docker history`. Compare like with like; the layer sum is the
conservative figure.

| Date | Task | Change | Before | After | Saving |
|---|---|---|---|---|---|
| 2026-12-02 | TASK-014 | `npm cache clean --force` in the three npm steps | 3.15 GB (layers: pi 277 MB, anthropic-no-timeout 15 MB, pi-searxng 355 MB) | 2.84 GB (layers: 180 / 11.2 / 229 MB) | 227 MB by layer sum; 309 MB by `docker image inspect` |
| 2026-12-03 | TASK-006 | optional browser stack, `INSTALL_BROWSER=true` (Playwright 1.65.1 Chromium, Xvfb, x11vnc, noVNC, fonts) | 2.86 GB (default) | 4.23 GB with the option | **+990 MB** by layer (Chromium 419 MB, the rest its system libraries, display, VNC and fonts); default build unchanged (the step is 4.1 kB when off) |
| 2026-12-03 | TASK-008 | browser MCP servers (`@playwright/mcp` 0.0.86, `chrome-devtools-mcp` 1.13.0), with `INSTALL_BROWSER=true` only | 4.23 GB (browser build) | 4.27 GB | **+38 MB** to a browser build; default build unchanged (4.1 kB step) |
| 2026-12-05 | TASK-011 | `.dockerignore` (`.git`, `.github/`, `.claude/`, `.env`, `.env.*`, `helperrepos/`, `docs/`, `tasks/`, `tests/`) | 2.86 GB; build context 2.60 MB, 545 files (local `.env` and `.env.wsl` included) | 2.86 GB, all 29 layers identical; build context 0.41 MB, 58 files | none in the image (as expected); the context is 84% smaller and no longer carries local settings files |
| 2026-12-05 | TASK-013 | pi-searxng: `npm prune --omit=dev --omit=peer` after its build (drops TypeScript, dev dependencies, and the second copy of pi with its provider SDKs that npm installs as a peer dependency) | 2.86 GB (layer 230 MB; `node_modules` 219 MB) | 2.62 GB (layer 21.8 MB) | **208 MB** by layer; 239 MB by `docker image inspect`. Larger than D2's ~31 MB estimate, which counted dev dependencies only |
| 2026-12-06 | TASK-015 | `INSTALL_DOTNET` build option (default `true`); `false` leaves out the Microsoft package repo and `dotnet-sdk-10.0` | 2.62 GB (default; .NET layer 647 MB) | default 2.62 GB, unchanged; **1.74 GB** with `INSTALL_DOTNET=false` (the step is 4.1 kB) | **647 MB** by layer; 879 MB by `docker image inspect`, with the option off. Matches D3's measured 647 MB |
| 2026-12-06 | TASK-016 | apt without recommends (toolset and .NET steps); `software-properties-common` dropped; `python3`, `xz-utils`, `bzip2`, `file`, `less`, `patch`, `xxd` installed by name. Gone with it: systemd, dbus, PackageKit, the Python libraries of `software-properties-common`, and .NET's `dotnet-sdk-aot-10.0` (Native AOT, unusable without `clang`) | 2.62 GB (layers: toolset 371 MB, .NET 647 MB) | 2.42 GB (layers: 286 / 577 MB) | **155 MB** by layer; 203 MB by `docker image inspect`. Within D4's measured ~91 MiB for the toolset plus the AOT pack (58 MiB) |
| 2026-12-06 | TASK-017 | `INSTALL_EXTRAS` build option (default `true`): `mc`, `expect`, `sshpass`, `screen`, `libxml2-utils` moved to their own apt step, skipped when `false` | 2.42 GB (default) | default 2.42 GB (+1 MB for the separate step); **2.39 GB** with `INSTALL_EXTRAS=false` (the step is 4.1 kB) | **57.9 MB** by layer (the extras step); 28 MB by `docker image inspect`, with the option off. D5 estimated ~16 MiB installed without recommends |
