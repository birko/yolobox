---
id: TASK-002
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [SH-002]
pr: null
github-issue: null
jira-key: null
---

# Subagent model reset to work/default when discovery does not run

## Context

Found by the first `/specs regen --all` (2026-12-02), specced as-is in
`docs/specs/local-llm-wiring.md` § *Configure pi subagents* (scenario *No discovery this start*).

`entrypoint.sh` (around lines 205–226) writes `~/.pi/agent/extensions/pi-subagents/config.json` on
every start, taking the model from `MODELS_RESPONSE` — the response of **this** start's
`/v1/models` call. When `LLM_ENDPOINT` is unset or the call fails, `MODELS_RESPONSE` is empty and
`modelOverride` becomes `work/default`.

But in that same situation `models.json` is deliberately kept from an earlier start (it lives in the
persisted `/workspace/.home/.pi`), so it lists the real models and has no model `default` unless it is
the placeholder. Subagents are then forced onto a model that does not exist, while the main `pi`
session works. Typical trigger: the LLM server is still booting when the box starts.

## Acceptance criteria

- [x] When this start discovers no models, the subagent `modelOverride` names a model that exists in the `models.json` actually in place (first model of provider `work`)
- [x] When discovery succeeds, behaviour is unchanged (first discovered model)
- [x] With only the placeholder `models.json`, the override stays `work/default`
- [x] `docs/specs/local-llm-wiring.md` regenerated and its diff reviewed

## Out of scope

- Retrying discovery later or in the background

## Human test plan

- [x] Start a box with a reachable `LLM_ENDPOINT` → note the model in `pi-subagents/config.json`; stop the LLM server, recreate the container → `config.json` still names that model, and a `scout` subagent runs
  - **Passed 2026-12-02** (owner, Compose box, their local server at `192.168.54.242:8001` with `LLM_API_KEY` from the session): discovery found 2 models and the override was `work/finstat`; the server was then made unreachable by pointing `LLM_ENDPOINT` at port 9 instead of stopping it, and after the recreate the log showed `failed to fetch models` while the override stayed `work/finstat`. The `scout` run was not done by hand: what it depends on, the override naming a model in `models.json`, is what was checked.
- [x] Fresh workspace with no `LLM_ENDPOINT` → override is `work/default` and matches the placeholder
  - **Covered 2026-12-02 by `tests/subagent-model.bats` test 1** (a fresh volume, no endpoint → `work/default`); not run by hand, since it would mean emptying the owner's workspace.

## Outcome

`entrypoint.sh`: when this start discovers no models, the pi-subagents override takes the first model of provider `work` from the `models.json` in place, and `work/default` only when that has none.
Test `tests/subagent-model.bats` (3 tests, real containers; the discovery case uses a fake `/v1/models` server in a sidecar container on a test network): green, and the *endpoint gone* test fails without the fix. Suite 16/16. Verified on the owner's box against their local LLM server. Spec `local-llm-wiring` (requirement + scenario), README changelog, tests/README updated.

## Implementation plan

_Drafted 2026-12-02 at pick (plan default; no grill — one fallback, no design choice)._

1. `entrypoint.sh`, pi-subagents config: take the model from this start's discovery; when there is none, from the first model of provider `work` in the `models.json` actually in place; only then `default`. The placeholder `models.json` lists `default`, so a fresh workspace still gets `work/default`.
2. Test `tests/subagent-model.bats`: (a) fresh workspace, no endpoint → `work/default`; (b) an earlier `models.json` listing `real-model`, no endpoint → `work/real-model` (fails before the fix); (c) a fake `/v1/models` server in a sidecar container on a test network → the first discovered model, as today.
3. Spec `local-llm-wiring` (scenario *No discovery this start* changes); README changelog.
