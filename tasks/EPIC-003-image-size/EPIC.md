---
id: EPIC-003
# status — one of: planned, in-progress, done, cancelled
status: in-progress
created: 2026-12-02
owner: human
affects: []
# kind: omit for a normal epic; `review-intake` marks the epic a review pass was filed into
# source: review-intake epics only — the pass that produced the findings, plus where they came from ("security-review <date>", "code-review <PR>")
# accepted-divergence: ["DV<x> <date> — <reason>"] — a roadmap rule this epic trips on purpose; see roadmap § Accepted divergences
---

# Image size

## Area of concern

How big the box image is and what it costs to build, download and run side by side. Lasting area: size regressions land here too.

Stakeholder side: [FEATURE-003](../../docs/features/FEATURE-003-smaller-image/) — decisions and status live there.

## Success criteria

- Every size change is measured and recorded before/after
- Upstream-neutral savings are offered back to krivulcik/yolobox
