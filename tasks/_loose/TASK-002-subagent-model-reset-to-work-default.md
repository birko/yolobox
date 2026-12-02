---
id: TASK-002
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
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

- [ ] When this start discovers no models, the subagent `modelOverride` names a model that exists in the `models.json` actually in place (first model of provider `work`)
- [ ] When discovery succeeds, behaviour is unchanged (first discovered model)
- [ ] With only the placeholder `models.json`, the override stays `work/default`
- [ ] `docs/specs/local-llm-wiring.md` regenerated and its diff reviewed

## Out of scope

- Retrying discovery later or in the background

## Human test plan

- [ ] Start a box with a reachable `LLM_ENDPOINT` → note the model in `pi-subagents/config.json`; stop the LLM server, recreate the container → `config.json` still names that model, and a `scout` subagent runs
- [ ] Fresh workspace with no `LLM_ENDPOINT` → override is `work/default` and matches the placeholder

## Implementation plan

_Populated by `/tasks plan TASK-002` — leave empty until then._
