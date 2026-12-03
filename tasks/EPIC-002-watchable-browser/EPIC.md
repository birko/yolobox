---
id: EPIC-002
# status — one of: planned, in-progress, done, cancelled
status: in-progress
created: 2026-12-02
owner: human
affects: []
# kind: omit for a normal epic; `review-intake` marks the epic a review pass was filed into
# source: review-intake epics only — the pass that produced the findings, plus where they came from ("security-review <date>", "code-review <PR>")
# accepted-divergence: ["DV<x> <date> — <reason>"] — a roadmap rule this epic trips on purpose; see roadmap § Accepted divergences
---

# A browser you can watch and take over

## Area of concern

A browser inside the box that agents drive and the user watches and takes over, reached over the box's SSH connection, locally or on a remote server.

Stakeholder side: [FEATURE-002](../../docs/features/FEATURE-002-watchable-browser/) — decisions and status live there.

## Success criteria

- An agent can fill a form in the box browser while the user watches it live and can take over
- Nothing new is exposed on the network; boxes built without the option are unchanged
