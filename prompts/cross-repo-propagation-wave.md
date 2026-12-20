# Cross-repo-propagation-wave runbook

Reusable execution instrument for propagating a merged upstream owner change across multiple consumers. Referenced by [`AGENTS.md` §Cross-Repo Propagation Waves](../AGENTS.md#cross-repo-propagation-waves). This is **execution protocol**, not design-system visual doctrine.

**Principle:** parallelize measurement and consumer staging; serialize authority, visual judgment, canonical writes, and closure. The parent coordinator is the single writer of every shared surface.

The generic contract (§0–§5) governs every wave. Two **typed profiles** supply the domain-specific manifest, census, and evidence fields: **Profile A — diagram / design-system vendor propagation** and **Profile B — execution-protocol carrier propagation**. Pick the profile that matches the owner change.

---

## 0. Owner lane (serial)

Nothing propagates from an unmerged owner branch. Once the owner change is reviewed and merged at an exact head, the coordinator records an **owner-delta manifest**. Generic fields (both profiles):

```text
owner canonical path + landed SHA
clauses / files explicitly marked for propagation
declared downstream carrier / consumer classes
expected impact + known neutral classes
```

The profile adds its domain-specific fields (below). The parent interprets the owner scope and pins each assignment to this manifest.

**Migration scope.** For a [path, identity or operating-model migration](../AGENTS.md#path-migration-reverse-consumer-enumeration), include the original objective and authorized owners in the existing manifest. Trace what people see or use back to what produces it. Record protected aliases and historical outputs, with reasons. Mark inaccessible surfaces explicitly. Discovery grants no write access.

**Delegating one consumer.** Before the worker acts, the parent identifies the wave and consumer, supplies the applicable procedure from this checkout (a reachable path and sections, or their operative text), and states the worker's role and limits. The worker reads the supplied procedure and role limits before starting. A census assignment is read-only and creates no worktree. A staging assignment covers only the cleared GREEN work in one exclusive worktree or staging copy. Both return evidence to the parent. The parent classifies the work and routes unresolved consumer-owned decisions to the consumer. Only the parent handles publication, live canonical and ledger writes, frozen snapshots and closure. A worker missing the procedure, role or limits holds the assignment.

---

## 1. Census wave (parallel, read-only)

One subagent per consumer/package/carrier. Strict read-only contract — **fetch and read only; write nothing, create no worktree.** Each is pinned to the owner-delta manifest and returns the profile's census fields plus the generic:

```text
authoritative base:   origin/main SHA (repo) or Dropbox content-hash (package); ALWAYS fetch first —
                      a local checkout may lag origin/main
local exceptions / deltas that must be preserved and NOT overwritten
direct-operation / handoff / frozen classification
proposed scope · unresolved ambiguity
GREEN / AMBER / RED / HANDOFF recommendation
```

The census is **measurement, not authority.** A finding that conflicts with `origin/main`, a live `VERSION.md`, the owner bytes, or the consumer ledger is a prompt to re-check. A failed lookup is `LOOKUP-FAILED`, never a false value.

**Execution topology (required receipt).** Delegate census and deterministic GREEN staging to subagents whenever the active environment provides them. A serial consumer order governs the sequencing of review, push, merge, and closure — it does **not** authorize the parent to perform every consumer's census and staging directly (`serial-delegated` runs one exclusive subagent per consumer even when merges are serialized). The wave closure records:

```text
subagent_capability_check   exact capability/tool inspected at wave start + result
subagents_available         yes | no
execution_mode              parallel-subagents | serial-delegated | parent-direct-fallback | parent-direct-exception
census_subagents            consumer -> agent (read-only; no worktree)
staging_subagents           consumer -> agent + exclusive worktree/staging area
fallback_reason             required for parent-direct-fallback
ASK_exception               required for parent-direct-exception (exact relay text, when ASK directs parent-only execution)
```

Record `subagents_available` from the capability check. Use the mode for that finding.

- With subagents available, delegate in `parallel-subagents` or `serial-delegated` mode unless ASK directs the exception below. Record both the read-only `census_subagents` and the exclusive `staging_subagents` mappings, separately evidenced even when one worker performs both phases.
- With subagents unavailable, use `parent-direct-fallback`. Record the `subagent_capability_check` evidence and the unavailability reason in `fallback_reason`.
- With subagents available and ASK explicitly directing parent-only execution for the named wave, use `parent-direct-exception`. Record the exact relay in `ASK_exception`.

Serial order alone never authorizes parent-direct execution.

---

## 2. Triage (parent coordinator, serial)

- **GREEN** — deterministic mechanical conformance in an exact scope. Match owner bytes where Profile A requires parity and canonical substance with local exceptions preserved under Profile B. Preserve consumer geometry, semantics, authority and intentional local policy. Version, raster, carrier and record treatment must be unambiguous, with measurable impact and no unexpected diff. → parallel staging.
- **AMBER** — a bespoke builder / local adapter; a local protocol exception requires interpretation; a skipped architectural generation; render impact changes committed artifacts; ambiguous version, date, carrier mapping or record treatment; a locally-modified owner file; or a clause's meaning depends on project architecture. → stage only the proven-mechanical portion and stop before interpretation. The parent rules first.
- **RED** — owner regression or unsafe mutation. → stop that leg, route upstream.
- **HANDOFF** — source data, semantics, project architecture, or source-of-intent judgment; or the wall/grant is absent. → project-owned; not a wave operation.

**AMBER resolution.** The parent may resolve an AMBER question by issuing an **exact bounded disposition**. After that ruling, the remaining deterministic implementation may be **reclassified GREEN and staged in parallel**. The evidence packet records both the original AMBER condition and the parent ruling — so a deterministic operation (e.g. a raster regeneration) does not remain permanently outside the lane once its only ambiguity is resolved.

Before writing to a granted consumer, apply the [at-rest gate](../AGENTS.md#at-rest-gate) in the same checkout.

---

## 3. Consumer staging (parallel, isolated)

Each GREEN consumer gets an **exclusive** work area.

**Repos** — isolated worktree from authoritative current state:

```bash
git -C <repo> fetch origin
git -C <repo> worktree add -b <unique-branch> <unique-path> origin/main
test "$(git -C <path> rev-parse HEAD)" = "$(git -C <repo> rev-parse origin/main)"   # confirm clean base
```

**Branch upstream.** Depending on the repository's Git configuration, a branch created from `origin/main` this way can take `origin/main` as its upstream; one wave's worktrees did. Before the first push, the parent reads the task branch's actual upstream, pushes to the task branch by name, and confirms the result:

```bash
git -C <path> rev-parse --abbrev-ref --symbolic-full-name '@{u}'   # prints the upstream, or fails when there is none
git -C <path> push -u origin <unique-branch>:refs/heads/<unique-branch>
test "$(git -C <path> rev-parse --abbrev-ref --symbolic-full-name '@{u}')" = "origin/<unique-branch>"
test "$(git -C <path> ls-remote origin refs/heads/<unique-branch> | cut -f1)" = "<reviewed commit>"
```

**Operator packages (D03/D04-style)** — byte-parity copy, live canonical untouched:

```text
copy the current canonical package at byte parity into a named staging area
edit ONLY the staging copy; leave the live canonical untouched until the parent's post-gate write
```

### Subagent / parent split (single contract)

```text
subagent:   read · census · create isolated worktree · edit · test · prepare a local commit · return evidence
parent:     inspect the final diff · push · open/update the PR · write the narrative · relay Stage-2 · merge
```

A staging subagent may prepare a local commit in its exclusive area. Workers never push, open or update a PR, merge, write the shared ledger, revise a live operator canonical, create or advance a frozen snapshot, or decide an unresolved consumer-owned adaptation. Give every browser worker a unique port and serving root; do not share one mutable `launch.json`.

The evidence packet is the profile's schema (below) plus, where a render change is claimed, before/after PNGs, a console log, and the exact viewport matrix.

**Print evidence.** Where a print change is claimed, establish print media before each PDF. A screen-media emulation left on from screen captures can carry into the PDF, so base and head print alike and the comparison proves nothing about print. Clear any media emulation before printing (in Chrome's DevTools protocol, `Emulation.setEmulatedMedia` with `media: ''`, or use a fresh page), then set print media where the tool requires it. Include a control that fails if screen media is still in effect: for example, a control print with an injected print-only rule whose marker text must appear in the PDF. Record the control's result with the prints.

---

## 4. Visual + semantic gate (centralized)

Do **not** delegate terminal visual/semantic acceptance to N independent agents. The parent — or the external Stage-2 advisor — inspects one consolidated packet and answers: does the composition read correctly? did a semantic relation change? is it legible at ordinary embed scale? **does the claimed neutrality match the actual pixels?** Byte-identity or a clean bbox matrix is necessary but not sufficient — this layer has repeatedly caught defects after geometry matrices were green. (Profile B analogue: does the re-synced clause preserve local exceptions and change no authority/review/sealing boundary?)

---

## 5. Merge, canonical writes, ledger (serial, parent only)

Only the parent performs: exact-head merge; branch retirement (remove the worktree **before** `--delete-branch`); live operator-canonical revision; frozen snapshot creation; companion placement; canonical/snapshot byte-parity check; consumer-ledger update advanced from the **live** current version (never a forecast number). **Never give the shared ledger to a propagation subagent** — one shared state surface, single-writer. Preserve the ownership division: the owner repo owns shared engines/CSS/support/exporters (or the baseline protocol); each consumer owns its source data, realization, stamps, rasters, sealed artifacts, and local protocol deltas.

**Migration verification.** Give the independent reviewer the former identity or behavior, intended result, authorized owners and access limits before showing the execution list. Reconcile their inventory with the list and check each discrepancy at its point of use. For example, reopen a renamed Project and check the visible label even if its sources load. Generate a fresh page or export from the maintained input and inspect it alongside the published result. A stale label or regenerated claim fails that check. A documented historical alias preserved for compatibility passes.

**Migration receipt.** Lead with what users can still encounter. For each use, record its source, observed result, evidence and disposition (verified, intentionally retained with reason, deferred, or unverified). For omitted or narrowed recommendations, record the original proposal, who changed it, why and the practical effect. Keep pending work and transfers visible with the owner, consequence, next check, missing evidence and any approval still needed. A sent handoff with no recorded disposition remains open. State exactly which results the evidence closes.

**Profile A ledger closure.** Reconcile every current record affected by the wave within the authorized ledger surface, including applicable render-obligation registry and notify-roster entries. Use accepted landing and production evidence to update render, stamp and companion state, shared-owner dependencies, completed checks and remaining obligations; supersede stale current claims while preserving historical records. Preserve excluded or protected sections exactly, and state the resulting coverage limit without treating preservation as conformance. Follow the existing ledger authorization, checkout and single-writer procedure. Do not rerun accepted checks solely for accounting.

---

## At-rest gate — classifying branch and local state

The gate (human + machine) is defined in [`AGENTS.md`](../AGENTS.md#at-rest-gate). Two clarifications the first dogfood run required:

**Branch-name presence is not itself active work.** A branch blocks the gate only when it carries related **unique work that is open, unmerged, unresolved, or actively checked out**. A closed-and-merged PR head whose change is already represented on current `origin/main` is **cleanup residue** (squash-merge leaves the ref; its commits are not `main` ancestors, so a diff against a later `main` can look like a revert). Classify it from the PR lifecycle and patch disposition — do **not** require branch deletion merely to make the gate pass. Such refs may be retired later as hygiene, after the parent verifies each maps to a merged or deliberately abandoned PR, but that cleanup is never a prerequisite and is not bundled into the wave PR.

**Machine evidence covers accessible checkouts, worktrees, branches, and remotes. Human confirmation covers related unpushed work on inaccessible machines or sessions.** Untracked local config (e.g. `.claude/`) is out of any authorized carrier scope and is left untouched — a fresh isolated worktree from `origin/main` does not inherit it.

---

## Profile A — diagram / design-system vendor propagation

**Owner-delta manifest adds:**

```text
contract category:    helper | engine | exporter | CSS | tokens | font-carrier | scaffold
affected pattern classes
expected live-render impact · expected export/raster impact
known neutral classes  (e.g. "landscape diagrams are byte-identical under this exporter")
```

**Census adds:** complete shell/builder census; current vendored blobs vs owner blobs (`git hash-object`); local adapters / duplicated or inlined pre-extraction `fit()`; committed-raster + stamp/version contract; diagram orientation per diagram (portrait height>width vs landscape — decides exporter render-impact).

**Evidence packet (`evidence.json`):**

```text
consumer · authorityClass (direct-operable | granted | handoff | frozen)
baseSha/contentHash · ownerSha + expected blobs
changedFiles · unchangedFilesExplicitlyChecked
ownerParity            per file: MATCH | DIFFERS | LOOKUP-FAILED
shellLoadOrder         helper-before-engine confirmed
callerOwnedValuesPreserved   clearance / maxScale / floors / bounds
liveFitMatrix · interactionMatrix   (zoom floor: no minus/wheel reversal; Fit idempotent)
exportAB               PNG page + PNG diagram, base vs head, per theme
rasterStampDisposition   what stamp/date does; whether a committed raster changes
temporaryFilesRemoved · headSha/stagingPath · unresolvedFindings · recommendation (STOP | READY)
```

---

## Profile B — execution-protocol carrier propagation

For deterministic re-sync of execution-protocol carriers marked for downstream propagation, **while preserving local protocol exceptions**.

**Owner-delta manifest adds:**

```text
owner clause path + landed SHA
clauses explicitly marked for propagation
declared downstream carrier classes   (AGENTS.md · required protocol procedure · templates · prompts)
```

**Census adds:** recipient carrier census; local exception / delta inventory; whether the clause is an intentional local divergence; substantive-equivalence comparison (the mapping is exact or substantively deterministic, not a blind string replace); authority / review / release / sealing boundaries checked; confirmation the grant text itself is unchanged unless *this* wave explicitly installs it; unrelated carrier text unchanged.

**Markdown readers.** For each added, moved, renamed or removed Markdown path, identify the readers, builds and repository-wide inventories that discover it. Verify intended publication or deliberate exclusion. Meet any same-commit inventory requirement and run the affected builds. For publication-sensitive paths, test for missing inventory entries and accidental exposure. Obtain separate authority for any edit outside the grant.

**Required procedure.** Census `protocol/procedures/handoffs-and-transcripts.md` with every root that installs its shortened handoff and transcript entries. Verify the relative path, exact procedure bytes at the shared owner pin, and digest in the installed root. Land the resolved root and matching procedure together per consumer, including consumers using ordinary full startup reads. Record pair parity in the carrier evidence. A missing, stale or unreadable required procedure leaves the installation incomplete. Apply the existing grant and at-rest gates.

**Current explanatory companions.** When an owner delta changes workflow meaning, include in the Profile B census the index-authorized live grounding-note, bootstrap, index or other current sections that state the changed clause. Check their substance, including materially equivalent wording within the declared affected sections. Prefer a concise owner pointer over a competing procedural copy; retain useful accurate summaries and legitimately owned local context. Correct only within the applicable authorization and ownership boundary; otherwise identify the exact outstanding path and needed disposition. A standing upstream-conformance grant covers declared carriers only: an explanatory-companion correction on a separately operated surface needs ASK's explicit grant, follows that surface's review lane, and is a parent-only canonical write. Preserve historical records. Report carrier parity and current explanatory conformance separately: `check.sh` does not establish the latter. A pin-only re-sync with unchanged rule substance does not trigger a fresh corpus-wide scan.

**Instantiated advisor carriers.** A bootstrap intentionally carries an advisor contract. Check the affected contract against its declared template basis, approved overlay dispositions and applicable owner changes; do not remove required text merely because it repeats an owner or force unrelated template updates. Canonical text conformance and deployed Project state are separate facts. This census grants no authority to change an overlay, write a canonical or remount a Project.

**Evidence packet:**

```text
consumer
ownerClausePath · ownerSha
recipientCarriers
localExceptionsPreserved
canonicalSubstanceMatched
explanatoryCompanions        (path · CONFORMS | CORRECTED | OUTSTANDING + needed disposition)
authorityBoundariesUnchanged
reviewMergeReleaseRulesUnchanged
unexpectedDiff
executionTopology (subagent_capability_check · execution_mode · census agent · staging agent + exclusive area · fallback_reason/ASK_exception if parent-direct)
recommendation (STOP | READY)
```

Protocol conformance is **GREEN only** when the owner clause has merged, the downstream carrier is known, the local text is not an intentional divergence, the mapping is exact or substantively deterministic, local deltas remain untouched, no authority/review gate changes, and the grant itself is not being changed. A new permission, a changed merge/review gate, a changed source-of-truth boundary, a changed local exception, a changed release/sealing policy, or a clause whose local meaning depends on project architecture is **AMBER** — census and stage the obvious portion, stop before writing the interpretation.

---

## Serial fallback

When subagents are unavailable, run the same phases sequentially — owner manifest → census → triage → staging → visual/semantic gate → merge/ledger — without weakening any gate. The parallelism is a throughput optimization; the gates are the contract.
