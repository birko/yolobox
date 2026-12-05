---
area: local-llm-wiring
generated-at: 4298d11c37ad327e2baede3d05234f1cc3e8a0b0
generated-on: 2026-12-05
sources:
  - entrypoint.sh
  - home/yolo/.pi/agent/extensions/anthropic-no-timeout/index.ts
  - home/yolo/.pi/agent/extensions/anthropic-no-timeout/package.json
  - home/yolo/.local/bin/deepseek_override
shaped-by: [FEATURE-001]
shaped-by-derived: true
shaped-by-unresolved: 0
---

# Wiring pi and Claude Code to local LLM and web-search endpoints

## Purpose

Points the agents in a box at the user's own model servers and web-search service instead of a
hosted API. At start-up it discovers the models a local endpoint offers and writes pi's model list,
the pi-subagents and pi-searxng settings and, on request, Claude Code's settings; it also ships a
pi transport tolerant of slow model servers and a command that tunes one model for DeepSeek-style
reasoning. Users rely on it to run the box against their own hardware without hand-editing JSON.

## Requirements

### Requirement: Discover models into pi's model list

The system SHALL, when pi is installed and `LLM_ENDPOINT` is set, request `<LLM_ENDPOINT>/v1/models` (trailing slash removed, 10-second limit, `Authorization: Bearer <LLM_API_KEY>` when a key is set) and, on a response with a `data` list, write `~/.pi/agent/models.json` with one provider `work` whose base URL is the endpoint, whose `api` is `LLM_API` (default `openai-completions`), whose key is `LLM_API_KEY` or `not-needed-for-local`, and which lists every discovered model with text and image input, zero cost, the server's `context_window` or 131072, and 8192 maximum tokens.

#### Scenario: Endpoint reachable

- **Given** `LLM_ENDPOINT=http://127.0.0.1:8001/` and a server listing two models
- **When** the container starts
- **Then** `models.json` has provider `work` with base URL `http://127.0.0.1:8001`, api `openai-completions` and both models

#### Scenario: Slow Anthropic-protocol server

- **Given** `LLM_API=anthropic-no-timeout`
- **When** models are discovered
- **Then** the generated provider uses api `anthropic-no-timeout`

### Requirement: Fall back to a placeholder model list

The system SHALL, when discovery is not attempted or fails, print a warning on failure, keep any `models.json` already present, and otherwise write a placeholder provider `work` pointing at `http://localhost:11434` with one model `default`; the file is made owned by the user and readable only by the user.

#### Scenario: Server down on first start

- **Given** no existing `models.json` and an unreachable `LLM_ENDPOINT`
- **When** the container starts
- **Then** a warning is printed and the placeholder `models.json` is written with mode 600

#### Scenario: Server down on a later start

- **Given** a `models.json` from an earlier start
- **When** discovery fails
- **Then** the existing file is kept unchanged

### Requirement: Configure pi subagents

The system SHALL, when the pi-subagents extension is present, write its `config.json` with a concurrency of 4, a model override of `work/<first model discovered in this start>` (when this start discovered none, the first model of provider `work` in the `models.json` in place, and `work/default` when that has none), the extra extension `anthropic-no-timeout` only when `LLM_API` is `anthropic-no-timeout`, and — when the pi-searxng extension is built — the `internet_search` and `web_fetch` tools mapped to it.

#### Scenario: Discovery succeeded with pi-searxng built

- **Given** discovery found model `qwen3` and pi-searxng is built
- **When** the container starts
- **Then** the subagent config overrides the model to `work/qwen3` and maps `internet_search` and `web_fetch` to pi-searxng

#### Scenario: No discovery this start

- **Given** `LLM_ENDPOINT` unset, or discovery failed, while `models.json` still lists real models from an earlier start
- **When** the container starts
- **Then** the subagent config overrides the model to the first of those models

### Requirement: Configure web search

The system SHALL, when the pi-searxng extension is built and `SEARXNG_URL` is set, write that URL (trailing slash removed) into the extension's `config.json`, because SSH sessions do not inherit the container's environment.

#### Scenario: Shared SearXNG configured

- **Given** `SEARXNG_URL=http://searxng.lan:9369/`
- **When** the container starts
- **Then** pi-searxng's config holds `searxngUrl: http://searxng.lan:9369`

### Requirement: Point Claude Code at a local endpoint on request

The system SHALL, when `CLAUDE_LOCAL_LLM` is `true`, resolve a base URL (`CLAUDE_BASE_URL`, else `LLM_ENDPOINT`), a token (`CLAUDE_AUTH_TOKEN`, else `LLM_API_KEY`, else `not-needed`) and a model (`CLAUDE_MODEL`, else the first model listed at `<base>/v1/models`), and write `~/.claude/settings.json` setting every Anthropic model slot to that model, the base URL and token, non-essential traffic off, a dark theme and the dangerous-mode prompt skipped, owned by the user with mode 600; when the base URL or model cannot be resolved it SHALL print a warning and write nothing.

#### Scenario: Model auto-discovered

- **Given** `CLAUDE_LOCAL_LLM=true`, `LLM_ENDPOINT` set and no `CLAUDE_MODEL`
- **When** the container starts
- **Then** `settings.json` names the endpoint's first model in every model slot

#### Scenario: Nothing to point at

- **Given** `CLAUDE_LOCAL_LLM=true` and neither `CLAUDE_BASE_URL` nor `LLM_ENDPOINT`
- **When** the container starts
- **Then** a warning is printed and no `settings.json` is written

### Requirement: Slow-server transport for pi

The system SHALL provide a pi transport named `anthropic-no-timeout` that any provider can select with `"api": "anthropic-no-timeout"`, speaks the Anthropic Messages protocol with streaming, disables the HTTP body and header timeouts, and when the request sets no maximum asks for one third of the model's `maxTokens`; the transport SHALL be available wherever the extension is loaded, including one-shot `pi -p` and pi-subagents child processes.

#### Scenario: Long generation on slow hardware

- **Given** a provider using `anthropic-no-timeout` against a server that pauses for minutes between chunks
- **When** pi streams a reply
- **Then** the request is not aborted by a body timeout

#### Scenario: One-shot and subagent processes

- **Given** a provider using `anthropic-no-timeout` and the extension loaded (by default, or with `--no-extensions --extension <path>` as pi-subagents starts a child)
- **When** `pi -p` sends a prompt to one of its models
- **Then** the reply comes from that provider's server, not `No API provider registered for api: anthropic-no-timeout`

### Requirement: DeepSeek reasoning profile command

The system SHALL provide `deepseek_override <model_id> [provider]` (provider defaulting to `work`) that finds pi's `models.json` (via `PI_MODELS`, the user's home, or the known box paths), applies a DeepSeek reasoning profile to the named model (reasoning on, text input, 144072 maximum tokens, a 1,000,000-token context, DeepSeek thinking format and level map), keeps the model's cost when any rate is non-zero and otherwise sets the default DeepSeek rates, writes the file back with mode 600, and exits with an error when the file, provider or model is not found.

#### Scenario: Apply to a discovered model

- **Given** `models.json` with provider `work` listing model `deepseek-r1` at zero cost
- **When** the user runs `deepseek_override deepseek-r1`
- **Then** the model gets the reasoning profile and the default DeepSeek cost, and the command reports `cost: default`

#### Scenario: Unknown model

- **Given** no model `nope` in provider `work`
- **When** the user runs `deepseek_override nope`
- **Then** the command prints an error and exits with status 1 without changing the file
