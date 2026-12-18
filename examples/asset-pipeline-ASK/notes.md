# pipeline Notes

[`apexSolarKiss/pipeline`](https://github.com/apexSolarKiss/pipeline) is the mature working example for the control-surface workflow and the primary pressure surface for rule evolution.

## Operating Model

ASK assigns one repo-attached executor per branch and authorizes changes. Codex is the default executor. ASK can also assign Claude Code. GPT is the standing advisor and reviews the work outside the execution thread without repo-write authority.

The project ran on the legacy split-execution model (Model A) earlier in its history. Model A was sunset once direct ASK-to-Claude Code execution proved out at scale — substantially less ceremony, faster iteration, and direct ASK-to-Claude conversation in place of operator-as-go-between. **pipeline** later adopted the current advisor–executor topology, adding GPT as an external review surface without restoring the old prompt-compiler/executor chain.

The repo's [`AGENTS.md`](https://github.com/apexSolarKiss/pipeline/blob/main/AGENTS.md) is the most advanced live working example in the family and a pressure-source for the protocol repo's shared execution-protocol core, [`protocol/AGENTS.shared.md`](../../protocol/AGENTS.shared.md) — the distributable body each consuming repo resolves verbatim into its own `AGENTS.md` between the shared markers.

## Lifecycle Stage

Operational. The target repo exists, repo-local files are authoritative, milestone-anchored learnings are accumulating, and the workflow is producing artifacts at meaningful pace.

The earlier instantiation-phase note (used when the repo did not yet exist) is preserved here as an example of how an instantiation-first project transitions through bootstrap into operational use.

## Selected Anchors

These are not policy, but they show what the workflow has produced when applied at scale:

- **Curation event modeled as first-class.** The schema represents curation events as first-class records: provenance fields (`capture_reason`, `captured_at`, `source_attachment_id`, `capture_notes`, `curation_pattern`, `curator`) record the decision information for curation, one of the project's load-bearing creative-discretionary acts, and `asset_attachment` carries the asset itself. Generic process rules cannot stand in for domain-specific structural decisions like this.
- **Curation patterns surfaced through real test work.** Five distinct curation patterns (algorithmic, agent-proposed-human-ratified, batch-output-no-curator-selection, agent-vision-proposed-human-ratified, human-cross-round-authorship-bearing-curation) — each anchored to a specific test artifact and PR.
- **Milestone-5 thin-bridge limitation surfaced and resolved.** Earlier governed-asset rows were text-references only; an asset_attachment field (multipleAttachments with attachment-copy writeback) made governed assets self-contained. Backfill resolved 9 of 11 prior rows; 2 unrecoverable rows surfaced the architectural cost of the thin-bridge.
- **Airtable changes require authorization.** **pipeline** plans each change and summarizes the result. Its [Airtable Mutation Discipline](https://github.com/apexSolarKiss/pipeline/blob/main/AGENTS.md#airtable-mutation-discipline) waives individual ASK approval only for covered actions on a test copy the authorized job explicitly names as replaceable. Retained demonstrations, evidence and working reviews stay protected even there. ASK can authorize a bounded batch.
- **Article anchors.** The [reading list in the **pipeline** README](https://github.com/apexSolarKiss/pipeline/blob/main/README.md#where-the-full-evidence-trail-lives) links to the published articles in chronological order.

## What This Example Surfaced For The Protocol Repo

- The aging-rate principle as the load-bearing rationale for the source-of-truth split
- Session topology / single-writer discipline as a real failure mode worth encoding as a rule
- Why-the-rules-exist framing: workflow rules make reasoning inspectable across ASK, the executor, and any configured advisor while preserving single-writer mutation; the advisor/executor seam is the standard pressure surface, not the only valid path
- The grounding note's narrower scope when ephemeral task state handles per-conversation tracking and private agent memory remains a persistent, non-authoritative cache rather than a tracking surface

These all flow into the protocol repo's current [`AGENTS.md`](../../AGENTS.md), [`docs/architecture.md`](../../docs/architecture.md), and the templates.
