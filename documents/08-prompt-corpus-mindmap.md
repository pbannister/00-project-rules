# Prompt Corpus Mind-Map

A visual map of the prompt files drawn below, grouped by role and load condition.

As of 2026-12-08, the map covers the imported common corpus under `common.in/prompts/` and the project's own `prompts/` tree.
The project's `prompts/10-project.md` and its glossary, features, tasks, and episodes are local; the rest is imported.

The always-loaded baseline applies to every task and is imported.
It lists `common.in/prompts/flavors/01-semantic-sort-naming.md`, which also appears under Language flavors, so that file loads on every task.
Capability files load only when a task touches them.
The remaining language-flavor files load only when a task touches them.
An authoring guide loads when its artifact is written or validated.
The shared feature and episode files are imported; the project's own feature, task, and episode files are dispatched work, not standing rules.
The glossary is a reference and defines no rule; it is local.

Load a non-baseline branch only when the task touches it.

```mermaid
mindmap
  root((rules))
    Imported baseline (common.in/prompts/)
      01-contract.md
      02-workflow.md
      03-conventions.md
      common/01-universal-rules.md
      flavors/01-semantic-sort-naming.md
    Imported capabilities (load only when touched)
      capabilities/artifacts/01-generated-documentation.md
      capabilities/artifacts/02-version-information.md
      capabilities/artifacts/03-generated-data-products.md
      capabilities/artifacts/04-release-and-publishing.md
      capabilities/artifacts/05-pinned-dependencies.md
      capabilities/execution/06-execution-boundary.md
      capabilities/execution/07-session-log.md
      capabilities/execution/08-delegation-authority.md
      capabilities/execution/09-failure-attribution.md
    Imported language flavors
      flavors/01-semantic-sort-naming.md
      flavors/02-cpp-conventions.md (C++)
    Imported authoring guides (how-to-write-*.md)
      how-to-write-tasks.md
      how-to-write-features.md
      how-to-write-episodes.md
      how-to-write-research.md
    Imported shared requirements
      features/02-project-pages.md
      features/03-formal-rules-cycle.md
      episodes/01-episode-template.md
      episodes/02-episode-plan.md
    Imported prose pipeline
      prose/README.md
      prose/01-prose-scoring.md
      prose/02-prose-improvement.md
      prose/03-prose-supervision.md
    Project rules (prompts/, local)
      common/03-glossary.md
      10-project.md
      features/*.md
      tasks/*.md
      episodes/*.md
```
