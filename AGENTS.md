# YoloBox

> A sandboxed Docker environment for running Claude Code in autonomous mode (`claude --dangerously-skip-permissions`) without risking your host system. — `README.md`

This is the `birko/yolobox` fork of `krivulcik/yolobox` (`origin` = fork, `upstream` = colleague's repo).

- **Stack:** Docker image on Ubuntu 24.04 (`Dockerfile`), bash (`entrypoint.sh`, `yolobox-redeploy.sh`), PowerShell (`yolobox-wslc.ps1`), Docker Compose, and TypeScript for the bundled pi extension (`home/yolo/.pi/agent/extensions/anthropic-no-timeout/`)
- **Kind:** service — a container running `sshd`, plus command-line launch scripts (inferred from the repo; it does not declare a kind)
- **Task tracking:** `tasks/` (local) — see [tasks/README.md](tasks/README.md)
- **Feature lifecycle:** `docs/features/` — see "How we work" below
- **Specs:** `docs/specs/` — capability specs harvested *from code* via `/specs` (never hand-written; regen offered at story close)
- **Changelog:** the `## Changelog` section of `README.md` (dated entries) — what shipped, for humans. There is no separate `CHANGELOG.md`; see the documentation rule under Conventions.

## How we work — feature lifecycle

Real work flows through a repeatable lifecycle so it stays **tracked, testable, reviewable, and visible to stakeholders** (stakeholders not yet named). Don't jump straight to code for anything non-trivial.

```
idea ─▶ prototype ─▶ decisions ─▶ tasks ─▶ human-test ─▶ review
```

1. **Capture + grill the idea** — `/feature new`. The idea is interrogated until every branch is resolved; each branch becomes a *decision*.
2. **Prototype for stakeholders** — `/feature prototype`. A clickable HTML mockup, a markdown wireframe, or a code spike — whatever lets a stakeholder react to something concrete.
3. **Record decisions** — `/feature decide`. Every decision gets a state: **approved / deferred / changed / removed**, with rationale, date, and who decided. The ledger in `docs/features/FEATURE-NNN/decisions.md` is append-logged — we keep *why* things changed, not just the current value. This is for stakeholders to see the state of the work, not only for devs.
4. **Decompose into small tasks** — `/feature decompose` → `/tasks new`. Approved/changed decisions become atomic, independently-completable tasks under `tasks/`. Each task links back via `feature: FEATURE-NNN`. **This step comes before writing implementation code, always** — see the task-first gate under Working rules.
4b. **Entering an existing feature** — `/feature pick FEATURE-NNN`. It resolves what stage the feature is really at and offers the verb that unblocks it: undecided rows → `/feature decide`; **approved rows with no tasks → `/feature decompose`**; all tasks done → `/feature review`. It hands off to `/tasks pick --feature FEATURE-NNN` only once real tasks exist — you never start implementing straight out of a feature folder.
5. **Make it testable** — every task carries a `## Human test plan` (in the TASK file). When unit/AI tests can't cover it (UI/UX, edge cases, system integrations), write concrete manual steps a tester can follow. Mark `N/A — fully covered by automated tests` only when that's genuinely true.
6. **Stakeholder status** — `/feature status` regenerates a plain-language rollup for stakeholders not yet named: decision counts, build progress, what's testable, where it stands.
7. **Review gate** — `/feature review`: a **completeness** check (every decision built + every task merged — code correctness was already reviewed *per task* at `/tasks close`, the merge gate) + verify every human-test plan was run + stakeholder sign-off. A feature is "done" only when all three pass; it's a completeness gate, not a wholesale code re-review. **Automated tests passing ≠ the feature works** — exercise the change in the real runtime (run the app / hit the endpoint / load the UI) before calling it done; if you only ran tests, say "verified headlessly, sign-off pending" rather than claiming it works.
8. **Changing something already shipped** — a later change to a `done`/signed-off feature is still a recorded **`changed`** decision, logged in the feature that *owns* the behavior (re-home if you hit it elsewhere), with the ripple traced (downstream constants, comments, other features' decisions). If the change has a **human-verifiable surface** (visual/UX/feel), **preview it first** — show a mockup or 2–3 options and get the user's pick before editing live files (a request that reads like "a small fix" is still a change to a stakeholder-facing surface) — then, when the change is already in the code, that feature reverts to `review` and its implementing task to `verify` until re-confirmed; when it is not built yet, the feature reverts to `idea`, the old task stays `done`, and the change arrives as new work through `/feature decompose`. A built **tests-only** change stays `done`. After the revert, run `/feature status FEATURE-NNN` — it touches four surfaces (`idea.md`, the task file(s), `status.md`, the features index) and isn't complete until all four agree. Never let an unverified change keep reading as done.
9. **Spec check at story close** — `docs/specs/` holds capability specs **generated from the code** (`/specs regen`), never hand-written. Closing a story (`/tasks close STORY-NNN`) offers a scoped `/specs regen` over the areas the story touched; the resulting spec **diff** is reviewed as a "was this behavioral change intended?" check. An unexpected spec diff at story close is a finding, not churn. (Needs `docs/specs/.map.yml` — run `/specs init` once the project has real code.)
10. **Production feedback re-enters the pipeline** — work flows back, not only forward. A field signal (user report, incident, monitoring alert) is triaged like any new work: a **regression** → a `tasks/` bug that ships **with a regression test** so it can't recur; a **missing capability** → a new feature; evidence that a `removed`/`deferred` **decision** was wrong → reopen it (`/feature decide` — a new `proposed` row linking the old). `done` is never the terminus; `done → field → triage → …` is the cycle.

**Ground truth & altitude — what gets recorded where.** `docs/BRIEF.md` stores the user's requests **verbatim**: the opening ask is **immutable**, and later requirement-changing requests are **appended verbatim** (dated, naming the feature they became). Every distilled doc (this file, `README.md`, each `idea.md`) reconciles *against* it — if they disagree, the brief wins (or the divergence is a logged decision). Record each change at the altitude that fits it:

| The change… | …is recorded in |
|---|---|
| introduces/alters a **requirement or scope** (what we build) | a `docs/BRIEF.md` amendment → new/changed feature |
| alters **how an already-requested feature looks/behaves** | that feature's `decisions.md` (a `changed` decision) |
| is a pure **implementation detail** (naming, data structure) | code / commits / `docs/architecture.md` |
| settles **what a word means here** | `docs/glossary.md` — vocabulary only, never decisions |
| settles **why we chose it**, for a choice that is hard to undo | a record under `docs/adr/` |

**The last two rows are `/domain`'s, and neither file exists yet.** Both are written on the **first real
term** and the **first choice worth explaining** — not scaffolded, because an empty glossary claims the
vocabulary was examined and found thin, and an empty `docs/adr/` claims nothing here was hard to undo. Run
`/domain` when you hit either; it decides whether a choice has earned a record, so don't pre-judge that here.

Append to `BRIEF.md` **only** for the top row — a refinement of already-requested scope is a *decision*, not a brief amendment. Recognizing "this is new scope, not a tweak", and capturing the verbatim text *before* paraphrasing it into a feature, is the agent's job, not something to wait to be asked.

**Why this exists:** tracking must go beyond a changelog of code. We track *decisions and their reasoning*, decompose into small verifiable units, and keep stakeholders informed of state throughout — not just at the end.

## Architecture

Nothing builds a multi-project solution here; the units are files:

- `Dockerfile` — the image: Ubuntu 24.04, SSH server (key-only), Node.js, .NET SDK, Claude Code CLI, and (when `INSTALL_PI=true`) pi-coding-agent with its extensions.
- `entrypoint.sh` — runs at container start: remaps the user to the host UID/GID, persists selected home files under `/workspace/.home` via symlinks, and generates box-specific config (pi `models.json`, pi-subagents `config.json`, Claude Code `settings.json`) from environment variables.
- `yolobox-strip-crlf` — removes Windows line endings from the files the image ships (run by the build) and from the workspace copies of home files (run by `entrypoint.sh`).
- `home/yolo/` — files copied into the container user's home at build (dotfiles, pi skills, the `anthropic-no-timeout` extension, `deepseek_override`).
- `skills/` — skills shipped with the image for both Claude Code and pi (today `box-browser`, with the browser stack); installed to `/opt/yolobox/skills/` and linked into the user's skill folders by `entrypoint.sh`.
- `docker-compose.yml` (+ `docker-compose.yml.template`, `.env.example`) — the Docker Compose launch path.
- `yolobox-redeploy.sh` — one-shot Docker launcher.
- `yolobox-wslc.ps1` (+ `.env.wsl.example`) — Windows launcher on the WSL container runtime (`wslc`).
- `deploy/searxng.portainer.yml` — the shared, external SearXNG service the web tools point at.

No `docs/architecture.md` exists yet.

## Conventions

This section is the project's **canonical, living rulebook** — the rules every change must follow so the codebase stays consistent. It lives here in the agent guide (not a side doc) **because this file is auto-loaded into every task's context** (as `CLAUDE.md`, or `AGENTS.md` behind a one-line `CLAUDE.md` import bridge) — that's what makes "the next task follows the same pattern" actually true. Keep it current (see *Keeping conventions current* below); `/verify-conventions` lints diffs against exactly these rules.

### Framework / stack
- Docker image on Ubuntu 24.04 (`Dockerfile`), bash (`entrypoint.sh`, `yolobox-redeploy.sh`), PowerShell (`yolobox-wslc.ps1`), Docker Compose, and TypeScript for the bundled pi extension (`home/yolo/.pi/agent/extensions/anthropic-no-timeout/`) — the approved foundation. Don't introduce a new framework or major dependency without recording it here first (a new dependency is a tracked decision, not a silent import).

### Output / UX rules

### Code structure & patterns
- **Optional components are gated by an `INSTALL_<X>` build argument that defaults to on**, and the off branch prints `Skipping … (INSTALL_<X>=…)` instead of failing. Model: `INSTALL_PI` in `Dockerfile`.
- **Third-party extensions are cloned at build time from a `<X>_REPO` / `<X>_REF` build-argument pair, never vendored** into this repo; yolobox owns only the box-specific config around them. Models: `PI_SUBAGENTS_REPO/REF`, `PI_SEARXNG_REPO/REF`; local clones go in the git-ignored `helperrepos/`.
- **pi extensions are installed into `/opt/yolobox/pi-extensions/<name>` (`$PI_EXTENSIONS`) in their own build step, and `~/.pi/agent/extensions/<name>` is a link there.** `~/.pi` is persisted in the workspace, so it must hold only links and user state, never a copy of image content: copying `node_modules` into a workspace on a Windows folder took ~35 minutes per rebuild (TASK-018). Never move an extension into place in a later step; that stores it twice.
- **Skills the image ships for Claude Code and pi live in `skills/<name>/`, are installed to `/opt/yolobox/skills/<name>`, and the entrypoint links them into `~/.claude/skills` and `~/.pi/agent/skills`** — links, for the same reason as the pi extensions above. An optional component's skill is linked only when its component is built in, and unlinked otherwise. Model: `box-browser` (TASK-008).
- **When the entrypoint edits a file the user also edits (`~/.claude.json`, `~/.pi/agent/mcp.json`, skill folders), it changes only entries it can recognise as its own, and removes only those when its component is gone.** Recognise them by something only yolobox writes (the `browser-mcp` command, a link into `/opt/yolobox`), never by name alone, so the user's own entries survive every start. Model: the browser MCP block in `entrypoint.sh`.
- **Every file the image copies from the repo goes through `yolobox-strip-crlf`.** The home is stripped right after `COPY home/yolo/`, and the step after the last `COPY` lists the box's files outside the home; a new `COPY` adds its target there. An old Windows clone holds CRLF files git reports as unchanged, and a script shipped that way fails with `python3\r: not found` (TASK-023).
- **Box-specific config is generated by `entrypoint.sh` from environment variables at container start, never baked into the image** (pi `models.json`, pi-subagents `config.json`, Claude Code `settings.json`).
- **Settings a command needs from an SSH session go to a file the entrypoint writes.** SSH sessions do not inherit the container's environment, so the entrypoint writes them to `/etc/yolobox/<name>.env` on every start, and a command meant to be run by hand reads that file first and its environment only when the file is absent. The file wins because a `docker exec` shell still carries the container's original values, and the file is the one place a person edits to retry. Model: `lifecycle-skills-update` and `/etc/yolobox/lifecycle-skills.env`.
- **No credentials in the image or the repo.** Secrets arrive as runtime environment variables only (README § Security Model).
- **Documentation travels with the change.** A user-facing change updates `README.md`, including a dated entry under its `## Changelog`; a new environment variable or build argument goes into both `.env.example` and `.env.wsl.example`.
- **Keep the fork upstreamable.** The lifecycle layer (`AGENTS.md`, `CLAUDE.md`, `docs/`, `tasks/`, the CI workflow) lives on this fork's `master` only. A change offered to `krivulcik/yolobox` goes on a branch cut from `upstream/master` that cherry-picks only the product commits, so no lifecycle file reaches upstream. Keep product diffs close to upstream's layout.

### Naming

### Testing
- Tests: bats-core 1.x, `tests/*.bats`, run with `bats tests/` against a locally built image (prerequisite, image override and surfaces in [tests/README.md](tests/README.md)); CI runs them after its build.
- Every new public capability gets tests; UI/UX and integration behaviour gets a Human test plan on its task.

**Verification is an attribute of the feature/task being built — not a separate parallel tree.** Don't grow a stand-alone, module-indexed test-checklist tree that's disconnected from `docs/features/` and `tasks/`; that's a third axis that drifts. Instead:

- **Automated tests live where this stack keeps them** (unit / integration / E2E) — a `tests/` tree, tests beside their source, or a sibling test project, as the Tests line above records — runnable, version-controlled, the single source of "proof it works". One organizing home per project, not scattered under `docs/`.
- **Layer automated coverage** (esp. for UI/web apps) — cheapest-first:
  1. **Generated smoke** — sweep *every* route/screen for "it renders + no console errors + no failed requests". Derive the route list from the app's own manifest/router so it's **self-maintaining** (new screens are covered automatically, zero per-screen authoring). This one layer covers the bulk of any "does the page load" checklist.
  2. **Authored happy-path flows** — a few hand-written E2E flows (create→…→delete) for the important entities, reusing shared page objects.
  3. **Manual judgement** — only what a human must eye (copy reads naturally, layout/feel, visual polish). Keep these as a **coverage ledger** (each item tagged `[auto]` — naming the spec/layer that covers it — or `[manual]`) or as the task's `## Human test plan` — co-located with the tests or the task, **not** a free-floating doc tree.
- **Acceptance criteria belong on the feature** (`docs/features/FEATURE-NNN/`, authored at `/feature decompose`) and the task's Human test plan — that's how "what must be true" stays tied to "why we built it".
- **Done-gate:** a task/feature is done only when **automated tests pass *and* its manual/acceptance checks were actually run** (see lifecycle step 7 — "automated tests passing ≠ the feature works"). The generated smoke is the floor, not the ceiling.

<!-- comment-rule:start -->
### Comments

Write the comment the code cannot carry, and nothing else. Judge each line by **what it carries, not how many there are**: a long block where every line earns its place is correct, and a comment restating the line below it is not.

**The test — delete the line, then ask where its content already lives:**

| It already lives… | Then |
|---|---|
| in the code itself — the name, the type, the signature, the line below | delete it; if the comment was compensating for a bad name, fix the name |
| in version history — the commit message, `git blame` | delete it; that is what the history is for |
| in the ticket — `tasks/` | delete it; if the work is not filed yet, file it (`/tasks spawn`) and then delete it |
| in a decision record — `docs/adr/`, the feature's `decisions.md` | delete it, or leave one line pointing at the record |
| in the project's own guide — `CLAUDE.md` § Conventions, or wherever this project records its standing rules | delete it, or leave one line pointing at the section |
| **nowhere** | **keep it, at whatever length it takes** |

Only *nowhere* survives, and it survives at **any** length. *Nowhere* means the content has no home but this comment — not merely that nobody has written it down yet. Content belonging in one of the first five rows goes there first, then the comment goes. Never delete the only copy of something: relocate it, then leave the pointer.

**A pointer is not a copy.** One line naming where the rest lives is what makes the destination reachable, and it always survives — a test comment naming the finding it pins and the mechanism it proves, a line citing the record that explains a choice. What fails the test is reproducing the content here.

**A doc comment is a published output, and its content is still checked.** A docstring, XML doc or JSDoc block is not commentary, so it survives even where it restates the signature — the published documentation needs it and a build may require it. It carries nothing else this section bans: judge each of its lines by what it adds beyond the signature. A line that adds nothing goes — unless the tag is structurally required, and then **fill it rather than delete it**. An empty `@param tolerance the tolerance` is the violation; the fix is saying what the caller cannot read off the type.

**These four are always violations, and none of them is about length:**

- **A changelog** — "2025-03-04 added X; 2025-05-11 renamed Y". Version history already has it.
- **A QA log** — "tested 3.4.2025, works". That belongs in the ticket, or in a test that asserts it.
- **A rationale essay above a declaration** — the paragraph arguing why this approach beat the alternatives. That is a decision record.
- **Ten lines of prose above one property, const, enum member or field.** The length is the symptom; the violation is that nine of them restate the name. The same ten lines above an algorithm whose correctness is not visible from the code are correct.

**Never report a comment for being long.** A thirty-line block explaining a non-obvious algorithm, a protocol quirk, or why the obvious implementation is wrong is compliant — every line carries something the code cannot. Comments that pass this test usually come out short, because most content has somewhere better to live; that is an outcome of the test, never a limit on it. Length is a reason to look, never a finding by itself.
<!-- comment-rule:end -->

### Keeping conventions current (register-on-introduce)
- When a change **introduces a new cross-cutting pattern** — a new framework/major dependency, a UI pattern, a new architectural layer or module shape, a new naming or testing convention — **record it in this section in the same change**. Updating the rulebook is part of "done", exactly like updating the decision ledger. A pattern that lives only in one file is not a convention; it's drift waiting to be copied wrong.
- If the change alters structure, update **## Architecture** too — a stale architecture doc is a defect, not stale-but-harmless.
- `/verify-conventions` flags a change that introduced a new pattern without recording it here.

### Working rules
- **Task-first gate (hard rule):** for non-trivial work, the task exists (`status: todo`, with acceptance criteria) **before any code is written — tests included** — and work starts by picking it (`/tasks pick`, which flips it to `in-progress` and, under `integration: pr-per-task`, cuts the task branch); then tick boxes as they're met. Code before task is a lifecycle violation, not a style choice. If you catch code already written without a task, **stop implementing**: backfill the task with honest status (`in-progress`, acceptance criteria reconstructed from the decision/request — never written after the fact and dropped straight into `verify`), then continue. Small conversational fixes can track at the parent EPIC level.
- **Plan before implementing.** A non-trivial task gets its `## Implementation plan` drafted *before* work starts — `/tasks new` auto-plans, and `/tasks pick` offers `/tasks plan` (default yes) for any task that reached work without one. Improvising an unplanned task is how scope quietly grows past the acceptance criteria. Genuine one-liners may skip it deliberately.
- **New scope discovered mid-work gets its own task — never an extra criterion on the one in hand.** When something surfaces outside the current task's acceptance criteria (a refactor the change exposed, a bug found in passing, a plan step that's really its own unit), **offer `/tasks spawn` unprompted** — don't widen the task, don't silently do the extra work, don't drop it. Spawn files the new task under the same parent, inherits its `feature:`, rewrites the displaced plan step to `→ deferred to TASK-NNN`, and reconciles the feature ledger (adding a `proposed` decision row when nothing covers the discovery, so it comes back through `/feature decide`). Widening an in-flight task destroys its acceptance list as an independent target — the task-first gate's failure arriving from the other direction.
- Before flipping a **non-trivial** task to `done`, run the review passes `/tasks close` step 5b lists, which say which always run and which only when the diff reaches them, then address the findings or note in the task why any are deferred — tests passing ≠ reviewed-and-conventional. Skip them only for a diff that step calls trivial (a pure rename, formatting, a typo that changes no meaning). **This `/tasks close` step *is* the merge gate** — for git/PR projects the default is one branch + PR per task (plus `/review` on the PR diff), and `done` means *merged*, not just locally reviewed — if the merge is deferred (stacked PR, external reviewer, batch-merge policy), the task stays `in-progress` with a `blocked:` field carrying the reason, and re-closes after `/tasks unblock`, never at `done`. Code is reviewed once, here, per task; `/feature review` then only confirms completeness, it doesn't re-run these wholesale.
  - **Security surface → one more pass.** If the diff touches auth/session, data access, user input, file/path handling, crypto, secrets/config, a new dependency, or a newly exposed endpoint, also run `/security-review` before `done`. Conditional, not routine — most diffs have none and say so in a line — but a task that touches one doesn't merge on a correctness pass alone. (`/feature review`'s security pass is optional and feature-wide; it is not a backstop for this.)
  - **These checks are agent-run, not CI-enforced.** The CI workflow gates build + tests; it does **not** run `/verify-conventions` or `/code-review` (they're agent skills). So the convention/review gate is a *convention the agent follows*, not a hard guarantee. To make it enforced, wire a git pre-commit hook (via the `update-config` skill) that blocks on convention/review findings — recommended once the rulebook above stabilizes.
- **Generated files are owned by their verbs — never hand-edit them.** `docs/features/*/status.md` and `docs/features/README.md` → `/feature status`; `tasks/README.md` (dashboard) → `/tasks triage`; `docs/specs/*.md` → `/specs regen` (only `.map.yml` is hand-edited). "Keep it current" means *run the owning verb*, not edit the file — a hand edit is silently overwritten on the next regeneration, so it's a lie with a countdown. If you catch a hand edit (yours or anyone's), re-run the owning verb so the generator's output wins. Keeping `docs/features/*/status.md` current matters — it's how non-devs see progress — and `/feature status FEATURE-NNN` is the only way to do it.
- **Status changes go through their verbs, never hand-edits.** `/tasks pick/close/cancel` and `/feature decide/review` are what set `status:` frontmatter, and `/tasks block/unblock` what add or remove the `blocked:` field — each carries gates and side effects (human-test check, convention/correctness review, dashboard + rollup regen, remote issue sync) that a direct edit silently skips. Hand-flipping `status: done` in a task file is the same violation as hand-editing a generated file: the state changes, but the process that makes that state trustworthy never ran.
- To see where things stand, use `/tasks` (the status snapshot is feature-aware — it cross-checks `docs/features/` and flags any drift) or `/roadmap` for the full epic→feature→task view plus a divergence audit. Both span the two trees, so "what's next / what's planned" never misses a feature.
- No `Co-Authored-By:` trailers in commit messages.

## Commands

```bash
docker build -t yoloimage .            # build the image (what CI runs: .github/workflows/build.yml)
docker compose up -d --build           # build + start a box via Compose (configure .env from .env.example)
./yolobox-redeploy.sh -n my-yolobox    # one-shot Docker launcher
bats tests/                            # run the test suite against the local yoloimage (needs Docker)
```

```powershell
.\yolobox-wslc.ps1 -Build -Connect     # Windows, WSL containers (configure .env.wsl from .env.wsl.example)
```
