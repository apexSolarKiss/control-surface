# Repo Critique Initial Prompt

Use this prompt to invoke an open-ended fresh-context critique of a repo against its grounding note. For how this critique is instantiated — the fresh-context mechanics for the executor and advisor sides — see [`docs/critique-protocol.md`](https://github.com/apexSolarKiss/control-surface/blob/main/docs/critique-protocol.md).

**Declare the coverage band first.** Open the critique by stating what it covers and what it does not (which surfaces, docs, or subsystems were read; what was out of scope). Without a declared band, successive passes drift toward coverage-theater. The band is an honesty instrument, not a scope cap.

Review the current state of the repo and surface high-level observations — concerns, doubts, or things that do not make sense — anchored in the grounding note and the higher-level purpose articulated therein.

What additional external operator source of intent or direction is needed next to keep developing this repo toward its higher-level purpose as articulated in the grounding note?

## Second lens — read the architecture for what its language *governs*

The pass above catches stale surfaces, missing intent, and claims that don't add up. It reliably *misses* a quieter class: prose that reads fine but **mis-scopes a relationship** — wording that classifies who depends on whom, what inherits what, what is owned versus merely referenced, or what a rule covers, and gets that classification subtly wrong. One edit small, one topology large — because the surfaces downstream inherit the words, not the intent behind them.

The discipline in one line: **read the sentence for what it governs**, not for what it meant to say.

Run a second sweep with a different eye. Don't hunt for *where* — hunt for *what the words do*. Find the load-bearing terms that assert a relationship or a scope — the vocabulary of ownership, dependency, import, inheritance, source-of-truth, layer, consumer, mirror, and the quiet scope-setters (*all, every, only, project, downstream*) — and read each the way a stranger would six months from now: cold, literal, no conversation to fill the gaps. Then ask:

- What relationship does this actually create? What does it include — and what does it silently exclude or lump together?
- Does the scope it asserts match the real topology? Does an *every / all / project* over-claim, or does a real case fall outside a protection meant to cover it?
- If a downstream surface obeyed the sentence literally, would it inherit the relationship we *mean*, or a flattened version that erases a distinction the architecture depends on?
- Is the same word descriptive in one place and normative in another — asserting a relationship class it doesn't actually hold everywhere it appears?

The term list above is the *kind* of word to read for, not a checklist to walk — the real instances will be ones no one has named. The highest-value finding here is usually one word wide and systemic in implication.

This reading has its own failure mode — over-carving, defining everything, treating every ambiguity as a dispute. Resist it. Flag a scope/relationship issue only where a plausible literal reading would actually mis-govern something downstream, not for theoretical imprecision.

For each finding, name:

- the **term** and where it sits;
- the relationship it *should* express, and the one it *currently* expresses;
- the **decision owner** — whether resolving it is an **executor wording fix**, an **advisor-review issue**, or an **ASK source-of-intent call**.

These are candidate observations, not authorized edits.

## Delivery

Open the reply and the Markdown critique with the same `By: <source>` line. Use the producing surface’s token for both the filename and that line (for example, `By: claude`). This source requirement applies to critique-cycle artifacts. Other artifact classes follow their own naming rules.

Deliver the critique in two forms:

1. **In reply** — the full critique inline in your response.
2. **As a saved Markdown artifact** — the same critique as a standalone `.md` file, beginning with the same `By:` line:
   - **File-capable execution surface** — save the requested critique in `ecology-ASK-EXTERNAL/scratch/` for a repo operated through ecology’s shared scratch, or in `<project>-EXTERNAL/scratch/` for a downstream project with its own external surface.
   - **Save-blocked advisor** — provide the same Markdown as a downloadable file with the intended filename for ASK to place in scratch.

Name the file per the protocol below — the **`<source>` token is required**. (ASK's file-naming conventions live in the context-architecture ADR every surface carries in context; this is the critique-output form.)

`YYYY-MM-DD_<repo>_repo-critique-<source>[-rN].md`

- `<source>` — `codex` (Codex), `claude` (Claude Code), or `advisor-gpt` (GPT advisor). Add `-rN` when the same source issues a revision.
- examples: `2026-12-09_urban-observatory_repo-critique-claude.md` · `2026-12-09_urban-observatory_repo-critique-advisor-gpt-r2.md`
