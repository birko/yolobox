---
id: TASK-020
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: in-progress
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-03
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [FIELD-003]
pr: null
github-issue: null
jira-key: null
---

# anthropic-no-timeout transport missing in one-shot pi

## Context

Found 2026-12-03 while verifying TASK-018 (pi extensions behind links); it reproduces on the image from
before that change, so it is not caused by it.

Observed in the image (pi 1.7.0): with a `models.json` provider using `"api": "anthropic-no-timeout"`,
`pi -p hi --model slow/m1 --no-tools` fails at once with `No API provider registered for api:
anthropic-no-timeout`, with the extension installed and with it removed alike. In interactive mode the
startup banner does list `anthropic-no-timeout` among the loaded extensions. So in one-shot (`-p`) mode
the transport the extension registers is not available — either the extension is not loaded in that mode,
or it registers too late, or it fails silently.

Why it matters: pi-subagents runs each subagent as a separate `pi` process, and the entrypoint adds
`anthropic-no-timeout` to its `extraExtensions` when `LLM_API=anthropic-no-timeout`
(`docs/specs/local-llm-wiring.md` § *Configure pi subagents*). If those processes behave like `pi -p`,
subagents on a slow Anthropic-protocol endpoint cannot reach their model. Not yet observed with a real
subagent run — that is the first thing to establish.

## Acceptance criteria

- [ ] Established whether a pi-subagents subagent can use a model on the `anthropic-no-timeout` transport (a real run against an Anthropic-Messages endpoint, or a stand-in server)
- [ ] If it cannot: the cause is found (pi's extension loading in one-shot/subprocess mode, the extension's registration, or the subagent config) and fixed in this repo where the fix belongs here, or reported upstream to pi / pi-subagents with a reproduction where it does not
- [ ] A regression test or a recorded reason why one is impossible

## Out of scope

- Changing which transport is the default (`LLM_API` stays `openai-completions`)

## Human test plan

- [ ] With `LLM_API=anthropic-no-timeout` against a real slow endpoint: run a `scout` subagent from pi → it answers

## Implementation plan

_Drafted 2026-12-05 at pick, after reproducing._

1. Reproduce in the image (pi 1.8.0) against a stand-in Anthropic Messages server: `pi -p` with a `models.json` provider on `anthropic-no-timeout` fails with `No API provider registered`.
2. Cause: pi resolves a model whose provider has no handler for its api through pi-ai's api registry (`getApiProvider`). The extension called `pi.registerProvider("anthropic-no-timeout", {api, streamSimple})`, which attaches the handler only to a provider of that name; it returns normally, so nothing reports it. Fix in the extension: register the transport with `registerApiProvider` from `@earendil-works/pi-ai` (the same registry pi reads).
3. Test `tests/anthropic-no-timeout.bats`: one-shot `pi -p`, and the exact child argument shape pi-subagents uses (`--no-extensions --extension <path>`), both against the stand-in server; proven to fail on the old extension.
4. README changelog, spec `local-llm-wiring`, tests README.
