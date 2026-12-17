# Critique protocol

The [ecology brief](../prompts/ecology-critique-initial-prompt.md) covers control-surface, method-ASK, design-system-ASK, the ASK public site, personal-context-system, pipeline and urban-observatory. The first five make up the core. Critique them only within that full review. **pipeline** and urban-observatory can also be reviewed separately. The same scope choices apply under formal isolation. PR reviews keep their own rules.

## Two kinds of entry prompt

There are two distinct kinds of prompt, and conflating them is a launch misfire:

- **Read-reliably prompts** set up *how a surface reads* before it does anything — the advisor bootstrap (advisor role + fail-closed connector read-path discipline) and working-session orientation for the assigned executor (see [the operating model](../README.md#operating-model) and the repo’s resolved [`AGENTS.md`](../AGENTS.md)).
- **Read-and-assess prompts** set up *what to read and what to judge* — the critique prompts.

A critique takes a read-and-assess prompt **directly**. Critics with filesystem access read the authorized sources directly. The GPT advisor’s connector read path is installed **once at the project level** — never re-pasted per invocation ahead of the critique prompt.

## Advisor bootstrap lives at the Project level

A GPT advisor surface is bootstrapped through two Project-level carriers: the **mounted surface bootstrap**, which carries the complete advisor contract, and the **thin Project Instructions floor**, which carries only the authority, wall, exact-source, and bootstrap-failure rules that must bind before any retrieval succeeds. Neither is pasted per thread. [`templates/advisor-project-bootstrap.template.md`](../templates/advisor-project-bootstrap.template.md) is the copyable master for the contract; [`templates/advisor-project-instructions.template.md`](../templates/advisor-project-instructions.template.md) for the floor.

What the Project's **Sources** mount is the surface **bootstrap** — one standing Markdown file carrying the advisor contract and the exact locator for the live source index. The index itself ([`templates/_INDEX-project.template.md`](../templates/_INDEX-project.template.md)) is **fetched at that locator, not mounted**, and the canonicals are fetched at the locators the index declares. Deployment contract: [`advisor-project-surface-architecture.md`](advisor-project-surface-architecture.md).

**Why once at the project level, not per thread:** re-pasting the advisor prompt into a Project that already holds a prior version in its thread history makes the model *review the revision* instead of *adopt the role* — a launch misfire the **bootstrap + floor pair** sidesteps, because both are installed at the Project level rather than carried into a thread. The advisor discipline (role + fail-closed connector read-path) is the durable asset; this is a relocation of *where* it lives, not a change to *what* it says.

The former per-thread `advisor-initial-prompt` is deprecated. Its current operative requirements are owned by the advisor-surface registry and the bootstrap template; the Project-Instructions template is only the pre-retrieval floor.

## Ordinary repo reviews

For pipeline or urban-observatory, replace only `repo-ASK` in the [repo brief](../prompts/repo-critique-initial-prompt.md) with the repository name. Retain the existing operator paths and the exact delivery instructions. The project’s grounding note and decision boundaries still apply.

Give GPT, Codex and Claude the same completed brief separately. Withhold peer drafts and any transcript passages that reveal them until all three memos are in. Disclose prior exposure. GPT may then fold the memos in its original thread. For formal isolation, use the [fresh-context procedure](#fresh-context-critique-on-the-executor-and-advisor-sides).

## Ordinary ecology reviews

Give GPT, Codex and Claude the same [ecology brief](../prompts/ecology-critique-initial-prompt.md) separately. Start a new GPT thread in the main `ecology-ASK` Project. For each executor, use a fresh session or an isolated critic without the working conversation. Withhold peer drafts and transcript passages containing them until all three memos are in. Disclose prior exposure. With Default memory, assume prior context may extend beyond the Project. Claim only that peer drafts were withheld.

GPT may then fold the memos in the same thread.

## Fresh-context critique on the executor and advisor sides

When ASK requests the [formal fresh-context cycle](https://github.com/apexSolarKiss/method-ASK/blob/main/docs/method.md#fresh-context-critique-cycle), isolate each critic from the working conversation and other critiques. Give each the same prompt and authorized durable sources. If isolation cannot be established, then stop the exercise.

- **Executor** // Start a fresh session or isolated subagent with access to the named files. A worker that inherits the parent conversation, even after compaction, does not provide fresh context.
- **GPT advisor** // Use a separate, empty Project with Project-only memory under [HOST-1](advisor-project-surface-architecture.md#host--hosted-project-configuration). It uses the **same mounted surface bootstrap** and **same thin Project Instructions floor** as the working Project. Fetch the index live at the bootstrap’s locator. Never mount it as a standing Source.
- **Synthesis** // Use a separate advisor thread outside the critic and execution threads. Give it the completed critiques. Keep the originals available alongside the folded plan.

## Attribution and execution

For new critiques and syntheses, use the same producing-surface token in the filename and the opening `By: <source>` line of both reply and memo. Use `advisor-gpt`, `codex` or `claude`. Existing `claude-code` labels remain valid for Claude Code. Historical `advisor-claude` labels identify the hosted Claude advisor.

Weigh the evidence in the fold. Retain consequential dissent, identify the owner of each action and flag decisions for ASK. Once ASK directs execution, the fold serves as the brief. Hold unresolved questions.

Both briefs use the same initial memo filename pattern. Authorized Codex and Claude saves go to `ecology-ASK-EXTERNAL/scratch/`. GPT provides a download. Name the target in the opening coverage statement. For same-day collisions use the next free `-rN` for that source. Check names only, preserve existing files and coordinate concurrent saves.

Name repo folds `YYYY-MM-DD_<subject>_repo-critique-synthesis-<source>[-rN].md` and ecology folds `YYYY-MM-DD_ecology-ASK_ecology-critique-synthesis-<source>[-rN].md`. Credit the producer of the fold. Summarize inline. Advisors provide a download. Assigned executors save ecology folds in `ecology-ASK-EXTERNAL/scratch/` and downstream folds in the mapped `<project>-EXTERNAL/scratch/`.

A critique or fold grants no write authority. Act only on ASK’s direction. For each repo, verify current state and follow its own `AGENTS.md` with one writer per branch. Stop at the exact scoped diff before commit. Direct execution requires explicit ASK authorization.

In the [paired path](../AGENTS.md#advisor-readable-review-objects), provide the minimum exact review object. Stage-1 review opens on ASK relay of the readiness receipt. ASK adjudicates on the advisor recommendation. Keep the Stage 2 advisor review of the pushed PR before merge. For conditional approval, the advisor verifies the fixes on the live PR before ASK relays approval.

For an authorized `personal-ASK/inheritable/` edit, follow the context architecture ADR’s dual-writer and snapshot rules. Only personal-ASK or the ecology executor may edit, with one writer per file per session. Limit supporting access to what the authorized change requires. Advisors remain read-only within their existing grant. Apply only the downstream relationships each source names. Keep private material out of the review and its outputs.

## The session-start prompt is not critique instantiation

For a Claude Code working session, [`prompts/claude-code-initial-prompt.md`](../prompts/claude-code-initial-prompt.md) is a **working-session bootstrap** — "you are about to *operate* on this repo: orient and await direction." It is scoped to one repo and ends by awaiting direction. It is **not** stacked before a critique: doing so mis-scopes a system- or repo-wide critique to a single working repo and stalls it on "await direction." A working session may open with it; a critique subagent does not.

## Coverage band — declare it first

After the byline, name the target and state what you actually checked, including any gaps. An ecology review might open like this.

```
Ecology review // read all seven grounding notes and checked the named repo sources.
Gap // the operator diagram package was unavailable.
```

An unavailable source limits the conclusions it can support.

## Package availability — non-repo surfaces are conditional on the reader

Some critique inputs are not repo files: the operator-side diagram packages (D03 topology, D04 wall/grant boundary), the live [`A-S-K.studio`](https://a-s-k.studio/) render, the operator-side trackers and source-of-intent masters. Whether these are readable **depends on the surface running the critique**:

- a **critic with filesystem access** reads the authorized package sources directly from disk;
- a **connector advisor** (GPT) reads them through whatever connectors the surface exposes: with a **Dropbox connector**, it can **search/fetch the operator-side source directly** (`VERSION.md`, `*.html`, `*.source.js`, scratch, root-canonicals) from the named `*-EXTERNAL/` path; without one, the source must be **mounted into the advisor Project's Sources** or uploaded.

So the rule is: **the connector advisor fetches the package source directly when a Dropbox connector is available; otherwise mount/upload it — and if neither reaches it, the advisor declares that leg "not reviewed."** A critique never claims to have reviewed a surface it could not read — the same read-path honesty required for repo files and PRs. Connector access is a read path, not a status change (a fetched scratch file stays scratch), and never browses private personal roots unless ASK names the exact path — see the read-path + wall guard in [`templates/advisor-project-bootstrap.template.md`](../templates/advisor-project-bootstrap.template.md).

**Consequence:** do **not** mount operator-side canonicals into the advisor Project's Sources by default. Where the connector exists, Dropbox is the **preferred live read path**. An advisor Project should normally mount **only the surface bootstrap** as a standing Source; the source index / path map is **fetched live** at the locator the bootstrap declares and is **not** a standing Source, and the canonicals are fetched at the locators the index declares.

Mounting or uploading a package source is a **temporary, task-specific fallback** — for a critique whose package the connector cannot reach or whose path is ambiguous. It is not another standing architecture carrier: retire it once live access returns. Deployment contract: [`advisor-project-surface-architecture.md`](advisor-project-surface-architecture.md).

## Related

- [`prompts/repo-critique-initial-prompt.md`](../prompts/repo-critique-initial-prompt.md) · [`prompts/ecology-critique-initial-prompt.md`](../prompts/ecology-critique-initial-prompt.md) — downstream repo and whole-ecology briefs.
- [`templates/advisor-project-bootstrap.template.md`](../templates/advisor-project-bootstrap.template.md) — the full advisor contract, mounted once per advisor Project.
- [`templates/advisor-project-instructions.template.md`](../templates/advisor-project-instructions.template.md) — the thin pre-bootstrap floor installed in the Project Instructions field.
- [`prompts/claude-code-initial-prompt.md`](../prompts/claude-code-initial-prompt.md) — the Claude Code working-session bootstrap (distinct from critique instantiation).
