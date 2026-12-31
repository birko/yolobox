# Tasks — yolobox

_Generated 2026-12-30 11:05. Run `/tasks triage` to refresh. **Do not hand-edit** — changes will be overwritten._

## Counts

| Status       | Epics              | Stories            | Tasks               |
|--------------|--------------------|--------------------|---------------------|
| planned      | 0                  | 0                  | —                   |
| todo         | —                  | —                  | 0                   |
| in-progress  | 1                  | 0                  | 1                   |
| verify       | —                  | —                  | 0                   |
| blocked      | —                  | —                  | 0                   |
| done         | 2                  | 0                  | 24                  |
| cancelled    | 0                  | 0                  | 1                   |

## In progress now

- [TASK-025](EPIC-003-image-size/TASK-025-offer-size-savings-upstream.md) — Offer the image size savings to krivulcik/yolobox (P3, agent) taken: task/TASK-025

## Tree

- EPIC-003 Image size — in-progress (8/9 tasks done)
  - (epic level) — 8/9 done
    - [x] TASK-010 Measure the image size baseline · FEATURE-003
    - [x] TASK-014 Clean npm caches in the layers that fill them · FEATURE-003
    - [x] TASK-011 Add a .dockerignore · FEATURE-003
    - ~~TASK-012 Set ownership in the layer that creates the files~~ · FEATURE-003
    - [x] TASK-013 Build pi-searxng in a separate build stage · FEATURE-003
    - [x] TASK-015 INSTALL_DOTNET build option · FEATURE-003
    - [x] TASK-016 Install system packages without recommends · FEATURE-003
    - [x] TASK-024 Tests for the .dockerignore and the npm cache cleanup · FEATURE-003
    - [x] TASK-017 INSTALL_EXTRAS build option · FEATURE-003
    - [ ] TASK-025 Offer the image size savings to krivulcik/yolobox ← in-progress, taken: task/TASK-025

## Loose tasks

- [x] [TASK-001](_loose/TASK-001-image-updates-to-pi-never-reach-existing-workspace.md) Image updates to ~/.pi never reach an existing workspace (P1, agent)
- [x] [TASK-018](_loose/TASK-018-pi-extensions-copied-into-workspace-on-every-rebuild.md) pi extensions copied into the workspace on every rebuild (P1, agent)
- [x] [TASK-002](_loose/TASK-002-subagent-model-reset-to-work-default.md) Subagent model reset to work/default when discovery does not run (P2, agent)
- [x] [TASK-003](_loose/TASK-003-launchers-disagree-with-readme.md) Compose and WSL launchers disagree with each other and the README (P2, agent)
- [x] [TASK-019](_loose/TASK-019-ssh-host-key-changes-on-every-rebuild.md) SSH host key changes on every rebuild (P2, agent)
- [x] [TASK-020](_loose/TASK-020-anthropic-no-timeout-missing-in-one-shot-pi.md) anthropic-no-timeout transport missing in one-shot pi (P2, agent)
- [x] [TASK-021](_loose/TASK-021-wslc-connect-before-sshd-is-up.md) wslc -Connect logs in before sshd is up (P2, agent)
- [x] [TASK-023](_loose/TASK-023-windows-line-endings-reach-the-image.md) Windows line endings in a clone reach the image unnoticed (P2, agent)
- [x] [TASK-026](_loose/TASK-026-local-home-files-reach-the-image.md) Local files under home/yolo/ that git ignores still reach the image (P2, agent)
- [x] [TASK-022](_loose/TASK-022-wslc-box-has-no-network-right-after-start.md) A fresh wslc box cannot reach github.com right after it starts (P3, agent)

<details><summary>Completed (2 epics)</summary>

- EPIC-001 Lifecycle skills inside the box — done (2/2 tasks done)
  - (epic level) — 2/2 done
    - [x] TASK-004 Install lifecycle skills at container start · FEATURE-001
    - [x] TASK-005 pi uses lifecycle versions of clashing skills · FEATURE-001
- EPIC-002 A browser you can watch and take over — done (4/4 tasks done)
  - (epic level) — 4/4 done
    - [x] TASK-006 Optional browser stack in the image · FEATURE-002
    - [x] TASK-007 browser-start and browser-stop commands · FEATURE-002
    - [x] TASK-008 Wire Playwright MCP and chrome-devtools-mcp to the shared browser · FEATURE-002
    - [x] TASK-009 SSH tunnel to the browser view from launchers and README · FEATURE-002

</details>
