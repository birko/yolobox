# Tests

Runner: **[bats-core](https://github.com/bats-core/bats-core) 1.x**. The repo has no package
manager for its shell and Docker code, so the runner is a one-time prerequisite rather than a
pinned dependency:

```bash
# Ubuntu / WSL
sudo apt-get install -y bats
# macOS
brew install bats-core
```

Run the suite from the repo root:

```bash
bats tests/
```

Test files are `tests/*.bats`. The surfaces worth covering are the image (`Dockerfile`: tools present,
build args honoured), the container start (`entrypoint.sh`: UID/GID remap, `/workspace/.home`
persistence, generated config) and the launchers (`yolobox-redeploy.sh`, `yolobox-wslc.ps1`).
Container-level tests need Docker on the machine running them.

No tests exist yet; `/populate-tests populate` authors them.
