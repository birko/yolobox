---
id: TASK-020
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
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

- [x] Established whether a pi-subagents subagent can use a model on the `anthropic-no-timeout` transport (a real run against an Anthropic-Messages endpoint, or a stand-in server)
- [x] If it cannot: the cause is found (pi's extension loading in one-shot/subprocess mode, the extension's registration, or the subagent config) and fixed in this repo where the fix belongs here, or reported upstream to pi / pi-subagents with a reproduction where it does not
- [x] A regression test or a recorded reason why one is impossible

## Out of scope

- Changing which transport is the default (`LLM_API` stays `openai-completions`)

## Human test plan

- [ ] With `LLM_API=anthropic-no-timeout` against a real slow endpoint: run a `scout` subagent from pi → it answers — **not run**: no Anthropic-Messages endpoint available; the owner accepted the stand-in-server test as the evidence (2026-12-05)

## Outcome

It could not: on pi 1.8.0 a model on the `anthropic-no-timeout` api failed in `pi -p` and in a pi-subagents child process (`--no-extensions --extension <path>`) with `No API provider registered for api: anthropic-no-timeout`. Cause in this repo's extension: pi resolves such a model through pi-ai's api registry, and the extension registered a provider named `anthropic-no-timeout` instead, which attaches the handler to that provider only and returns normally, so nothing reported it. The extension now calls `registerApiProvider` from `@earendil-works/pi-ai`. Not a pi bug, so nothing reported upstream.
Tests: `tests/anthropic-no-timeout.bats` (2) against a stand-in Anthropic Messages server: one-shot `pi -p` and the exact child shape pi-subagents uses; both failed on the old extension and pass now. Full suite 41/41 locally.
Security pass: no surface (a registration call inside an existing extension; no new input, dependency or endpoint).
Human test plan not run: no real Anthropic-Messages endpoint (a Team subscription gives no API key); the owner accepted the stand-in test (2026-12-05). Interactive mode was not checked separately; it uses the same registry.

## Implementation plan

_Drafted 2026-12-05 at pick, after reproducing._

1. Reproduce in the image (pi 1.8.0) against a stand-in Anthropic Messages server: `pi -p` with a `models.json` provider on `anthropic-no-timeout` fails with `No API provider registered`.
2. Cause: pi resolves a model whose provider has no handler for its api through pi-ai's api registry (`getApiProvider`). The extension called `pi.registerProvider("anthropic-no-timeout", {api, streamSimple})`, which attaches the handler only to a provider of that name; it returns normally, so nothing reports it. Fix in the extension: register the transport with `registerApiProvider` from `@earendil-works/pi-ai` (the same registry pi reads).
3. Test `tests/anthropic-no-timeout.bats`: one-shot `pi -p`, and the exact child argument shape pi-subagents uses (`--no-extensions --extension <path>`), both against the stand-in server; proven to fail on the old extension.
4. README changelog, spec `local-llm-wiring`, tests README.
