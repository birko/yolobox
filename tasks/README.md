# Tasks — yolobox

_Generated 2026-12-02 10:31. Run `/tasks triage` to refresh. **Do not hand-edit** — changes will be overwritten._

## Counts

| Status       | Epics              | Stories            | Tasks               |
|--------------|--------------------|--------------------|---------------------|
| planned      | 3                  | 0                  | —                   |
| todo         | —                  | —                  | 17                  |
| in-progress  | 0                  | 0                  | 0                   |
| verify       | —                  | —                  | 0                   |
| blocked      | —                  | —                  | 0                   |
| done         | 0                  | 0                  | 0                   |
| cancelled    | 0                  | 0                  | 0                   |

`todo` by priority: 4× P1 · 11× P2 · 2× P3.

## In progress now

_None_

## Tree

- EPIC-001 Lifecycle skills inside the box — planned (0/2 tasks done)
  - (epic level) — 0/2 done
    - [ ] TASK-004 Install lifecycle skills at container start · FEATURE-001
    - [ ] TASK-005 pi uses lifecycle versions of clashing skills ⏳ waits on TASK-004 · FEATURE-001
- EPIC-002 A browser you can watch and take over — planned (0/4 tasks done)
  - (epic level) — 0/4 done
    - [ ] TASK-006 Optional browser stack in the image · FEATURE-002
    - [ ] TASK-007 browser-start and browser-stop commands ⏳ waits on TASK-006 · FEATURE-002
    - [ ] TASK-008 Wire Playwright MCP and chrome-devtools-mcp to the shared browser ⏳ waits on TASK-007 · FEATURE-002
    - [ ] TASK-009 SSH tunnel to the browser view from launchers and README ⏳ waits on TASK-007 · FEATURE-002
- EPIC-003 Image size — planned (0/8 tasks done)
  - (epic level) — 0/8 done
    - [ ] TASK-010 Measure the image size baseline · FEATURE-003
    - [ ] TASK-011 Add a .dockerignore ⏳ waits on TASK-010 · FEATURE-003
    - [ ] TASK-012 Set ownership in the layer that creates the files ⏳ waits on TASK-010 · FEATURE-003
    - [ ] TASK-013 Build pi-searxng in a separate build stage ⏳ waits on TASK-010 · FEATURE-003
    - [ ] TASK-015 INSTALL_DOTNET build option ⏳ waits on TASK-010 · FEATURE-003
    - [ ] TASK-016 Install system packages without recommends ⏳ waits on TASK-010 · FEATURE-003
    - [ ] TASK-014 Clean npm caches in the layers that fill them ⏳ waits on TASK-010 · FEATURE-003
    - [ ] TASK-017 INSTALL_EXTRAS build option ⏳ waits on TASK-010 · FEATURE-003

## Loose tasks

- [ ] [TASK-001](_loose/TASK-001-image-updates-to-pi-never-reach-existing-workspace.md) Image updates to ~/.pi never reach an existing workspace (P1, agent)
- [ ] [TASK-002](_loose/TASK-002-subagent-model-reset-to-work-default.md) Subagent model reset to work/default when discovery does not run (P2, agent)
- [ ] [TASK-003](_loose/TASK-003-launchers-disagree-with-readme.md) Compose and WSL launchers disagree with each other and the README (P2, agent)
