# Profile — core-ecology

**Applies to:** `control-surface · method-ASK · design-system-ASK · personal-context-system · ASK` (the five-repo directly-operated ecology surface).
**Explicit exclusions:** `pipeline · urban-observatory` (separately-operated downstream consumers).
**personal-context-system:** applicable to this profile. Current carrier, hold, visibility, and propagation state live only in the operator protocol-consumer ledger.

*Owner explanation above is metadata and is NOT carried into a consumer. A consumer that adopts this profile carries only the fenced distributable body below, wrapped in `<!-- BEGIN profile: core-ecology -->` / `<!-- END profile: core-ecology -->` at byte parity.*

<!-- BEGIN profile-body: core-ecology -->
## Ecology intake specifics

- The core ASK ecology is a **declared multi-repo operating surface**: its repos share one external operating surface (`ecology-ASK-EXTERNAL/` for the studio repos; per-repo `<project>-EXTERNAL/` remains the ordinary standalone convention) while repo authority, grounding notes, and workflows remain separate.
- Routed handoffs into this surface land in the **shared intent inbox at the exact live path declared by the surface's current `_INDEX` and `_LAYOUT`**, carrying `-TBI`. A **fresh routed handoff awaiting first ingestion** resolves the overlay by renaming `-TBI` to `-ingested` in place; any other marked artifact — a PTX, an ordinary report, or a routed instance already ingested or dispositioned — has `-TBI` removed only, its underlying filename unchanged. The active inbox is `ecology-ASK-EXTERNAL/intent-INbox/`. Read its `_STATE.md` immediately before ingestion. An unreachable or malformed state record blocks ingestion. `OPEN` permits ordinary governed ingestion. `FROZEN` blocks all routed artifacts except those explicitly listed. `PARTIAL-HOLD` applies the same rule within the named scope. **Exceptions are exact filenames or explicitly `NONE`**. A category, a scope description or an omitted list is malformed. The record also carries the held scope, the ASK authorization locator, effective time and a review trigger. When a disposition requires a durable record, that record is written in the **shared ecology scratch** `ecology-ASK-EXTERNAL/scratch/` in the same bounded operation as the terminal rename. A co-located `-supersededA` intake artifact is retired lineage — never queue membership and never an ingestion event.
- **Movement between the five core repos is a hard repo-boundary reset**, not a cross-surface handoff: read the destination repo's grounding note and `AGENTS.md`, verify live state, and work under its own branch / diff / review / merge gates. Do **not** create a `-TBI` addressed to a surface this surface already operates **as a handoff marker** — though ASK may still apply the orthogonal terminal `-TBI` overlay to a same-surface artifact that must be fed or re-fed into an active thread, which produces ordinary active-context ingestion and no handoff, source-of-intent relation, or repo authority.
- **Physical co-location does not merge repo authority.** Sharing one external directory does not transfer decision ownership; resulting actions follow each owning repo's or canonical's governing workflow.
- The current membership of the directly-operated core is **operator-side topology, not repo truth**; the operator canonical is authoritative on which surfaces are in it. The **handoff-marker use** of `-TBI` applies to material crossing between separately-operated or walled surfaces. The orthogonal terminal overlay may also be applied to an eligible same-surface artifact or addressed copy under the preceding rule.

Method-altitude articulation: `method-ASK/docs/source-of-intent.md` §Inbound handoff TBI marker.
<!-- END profile-body: core-ecology -->
