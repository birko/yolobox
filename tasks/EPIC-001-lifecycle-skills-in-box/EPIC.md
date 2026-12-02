---
id: EPIC-001
# status — one of: planned, in-progress, done, cancelled
status: in-progress
created: 2026-12-02
owner: human
affects: []
# kind: omit for a normal epic; `review-intake` marks the epic a review pass was filed into
# source: review-intake epics only — the pass that produced the findings, plus where they came from ("security-review <date>", "code-review <PR>")
# accepted-divergence: ["DV<x> <date> — <reason>"] — a roadmap rule this epic trips on purpose; see roadmap § Accepted divergences
---

# Lifecycle skills inside the box

## Area of concern

Getting the team's project-lifecycle skills (feature, task, spec and review workflow) into the agents that run inside a box, for Claude Code and pi alike, without baking them into the image.

Stakeholder side: [FEATURE-001](../../docs/features/FEATURE-001-lifecycle-skills-in-box/) — decisions and status live there.

## Success criteria

- With the option on, a fresh box and a recreated box both offer the lifecycle skills to Claude Code and pi
- With the option off, a box behaves exactly as upstream's
