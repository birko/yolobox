# Brief

## Origin

Adopted onto the project lifecycle layer on 2026-12-02 (`/adopt-project`). No original brief
exists: yolobox predates the layer, and this fork (`birko/yolobox`) of `krivulcik/yolobox` was
taken as-is. The project's actual history lives in `README.md` (its `## Changelog` section) and
the git log, including upstream's merged pull requests.

## Amendments

<!-- Append-only. Each requirement-changing request after adoption lands here verbatim, dated,
naming the feature it became. -->

### 2026-12-02 — three requests carried over from the pre-adoption session

The original wording was not preserved; the requests reached this repo through a session handoff,
quoted here as written there:

> 2. **Lifecycle skills inside the container** — source repo `https://github.com/birko/project-lifecycle-skills` is **public**.
> 3. **Browser the user can watch and take over** (for filling inputs, comparing visuals)
> 4. **Shrink the Docker image** — first measure: build once and run `docker history yoloimage`.

Became FEATURE-001 (lifecycle skills inside the box), FEATURE-002 (a browser you can watch and
take over) and FEATURE-003 (a smaller box image). Request 3 was confirmed on 2026-12-02 as
working for a box on a remote server too, reached over SSH.
