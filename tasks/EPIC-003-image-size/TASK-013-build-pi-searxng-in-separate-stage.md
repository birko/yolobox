---
id: TASK-013
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: [TASK-010]
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# Build pi-searxng in a separate build stage

## Context

FEATURE-003 D2 (part). pi-searxng is cloned, `npm install`ed (dev dependencies included) and built with `tsc` inside the final image, so TypeScript and the dev dependencies stay in it. Build it in a separate stage and copy only `dist/`, `package.json` and production `node_modules` into the final image, owned by the user. Keep `PI_SEARXNG_REPO/REF` and the `INSTALL_PI` gate. Record the saving.

Upstream-neutral: offer back.

## Acceptance criteria

- [x] The final image has pi-searxng's `dist/index.js` and its runtime dependencies, without TypeScript or dev dependencies
- [x] `web_search` and `web_fetch` work in pi as before
- [x] `INSTALL_PI=false` still skips it
- [x] Size before/after recorded

## Out of scope

- pi-subagents (no build step)

## Human test plan

- [x] In a built box with `SEARXNG_URL` set: pi `web_fetch` on a known page returns Markdown; `web_search` returns results

## Implementation plan

_Drafted 2026-12-05 at pick, after measuring._

Approach changed from the Context's "separate stage": in the same build step, after `npm run build`, run `npm prune --omit=dev --omit=peer`. Same result in the image (no TypeScript or dev dependencies) with a one-line diff, closer to upstream's layout. Measuring found the larger waste is the **peer** dependency: npm installs a second copy of pi (`@earendil-works/pi-coding-agent` with its OpenAI, Anthropic, Google and AWS SDKs) into the extension, although pi itself loads the extension. 219 MB → 21 MB in a trial. The two runtime imports that are dev dependencies (`@earendil-works/pi-tui`, `@sinclair/typebox`) are provided by pi's loader.

1. `Dockerfile`: `npm prune --omit=dev --omit=peer` after the build.
2. `tests/pi-web-tools.bats`: a stand-in model calls `web_fetch` and `internet_search` (stand-in page and SearXNG), checks the results come back; and TypeScript and the peer copy of pi are absent.
3. Measure the image and layer before/after; record in `docs/image-size.md`; changelog.

## Outcome

_Closed 2026-12-06._

- `npm prune --omit=dev --omit=peer` after the build, in the same step (approach change recorded in the plan). Image 2.86 GB → 2.62 GB; the pi-searxng layer 230 MB → 21.8 MB (`docs/image-size.md`).
- Automated: `tests/pi-web-tools.bats` (3 tests) drives `web_fetch` and `internet_search` through pi against stand-ins and checks TypeScript and the peer copy of pi are gone. Full suite 44/44.
- Human test run by the user on the Compose box: `web_fetch` of example.com returned Markdown; with `SEARXNG_URL` pointed at a temporary local SearXNG (from `deploy/searxng.portainer.yml`), `web_search` returned 10 results. The first search attempt failed only because the box's `.env` had no `SEARXNG_URL`.
- `INSTALL_PI=false`: the prune is inside the existing gated `RUN`, so it is skipped with the rest.
- Review: one-line Dockerfile change plus tests and docs; no security surface (removes packages, adds none).
