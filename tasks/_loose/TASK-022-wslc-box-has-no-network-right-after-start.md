---
id: TASK-022
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P3
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-05
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [FIELD-005]
pr: null
github-issue: null
jira-key: null
---

# A fresh wslc box cannot reach github.com right after it starts

## Context

Field report, seen twice on the owner's machine (WSL 3.0.5, `.wslconfig` with `networkingMode=mirrored`):
on 2026-12-04 while testing TASK-021, and on 2026-12-05 during TASK-021's human test. Each time a freshly
created wslc container logged, during its entrypoint:

```
fatal: unable to access 'https://github.com/birko/project-lifecycle-skills/': Failed to connect to github.com port 443 after 34 ms: Couldn't connect to server
entrypoint: warning - lifecycle skills not updated (see the message above)
```

So the lifecycle skills are not updated on that start. The box warns as designed and
`lifecycle-skills-update` retries by hand. The Compose box has not shown this.

Seen again on 2026-12-05 while verifying TASK-019, and it is not only the first seconds: the box that had
started 31 minutes earlier still got `Failed to connect to github.com port 443 after 53 ms`, and `wslc build`
failed on Docker Hub with `dial tcp …:443: connect: network is unreachable`. So wslc's own network was down
on the host, not just the box's at start; the Windows host itself was online.

`wsl --shutdown` (2026-12-05) did not help: afterwards `wslc run --rm ubuntu:24.04` still failed to pull
with `network is unreachable`, while Docker Desktop on the same machine had network.

Cause not known. The failure comes after 34 ms, which looks like the container's network not being up yet
when the entrypoint runs, not a slow or blocked connection. Whether it persists after start-up, and whether
`networkingMode=mirrored` plays a part, has not been checked.

## Acceptance criteria

_Settled 2026-12-28 at pick, by the owner's choice: the runtime, not the box, was at fault, so the README route of the second criterion applies; no wait or retry is added at start._

- [x] The cause is found: whether outbound network is missing only for the first seconds of a wslc container, or longer
- [x] On a fresh wslc box the lifecycle skills are updated at start (for example by waiting briefly for the network or retrying the fetch), or, if the runtime cannot be helped, the README says so and how to retry
- [x] The Compose box's start-up is not slowed when its network is up

## Out of scope

- Making the entrypoint faster in general
- The pi refresh, unless it fails the same way

## Human test plan

- [x] `.\yolobox-wslc.ps1 -Connect` on a fresh container with `LIFECYCLE_SKILLS=true` → `wslc container logs` shows no `lifecycle skills not updated` warning
  - **Passed 2026-12-28:** the owner rebuilt and started the wslc box with `.\yolobox-wslc.ps1 -Build -Connect`; its log read `lifecycle-skills-update: updated https://github.com/birko/project-lifecycle-skills at d774fac`, with no warning.

## Implementation plan

_Drafted 2026-12-28 at pick._

1. Re-test wslc on the owner's machine: outbound HTTPS from a throwaway box, `git ls-remote` at the first moment of fresh containers, a Docker Hub pull, and a throwaway box with `LIFECYCLE_SKILLS=true`.
2. README: a "When wslc has no network" subsection under the wslc section (how to recognise it, what recovered it, how to retry), and a changelog entry.

## Outcome

- **Cause:** WSL's container network was down on the host, not missing for the first seconds of a box. On 2026-12-05 `wslc build` and plain `ubuntu:24.04` pulls failed with `network is unreachable` too, and `wsl --shutdown` did not help. After a Windows restart, on 2026-12-28: github.com from a throwaway wslc box 3 of 3 (about 0.2 s), `git ls-remote` to the lifecycle skills repo at the first moment of 3 fresh containers 3 of 3, `wslc pull busybox` fine, and a throwaway box with `LIFECYCLE_SKILLS=true` cloned the skills at d774fac with no warning.
- A wait or retry at start would not help when the whole WSL network is down, and the box already warns and offers `lifecycle-skills-update`; so the README now says how to recognise it and recover. The entrypoint is unchanged, so the Compose start is too.
