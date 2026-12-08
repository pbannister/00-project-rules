# README for prompts

In a consuming project, shared rules unpack into `common.in/prompts/` (non-version-controlled, pinned in `rules.lock`), while project-specific prompts live in `prompts/`.
The inherited documents that explain these rules unpack into `common.in/documents/`.

## Shared Prompts (`common.in/prompts/`)

- `01-contract.md` defines instruction precedence, authority, safety, interaction phases, and output rules.
- `02-workflow.md` defines the execution sequence for tasks.
- `03-conventions.md` defines formatting, naming, repository structure, and file operations.
- `how-to-write-tasks.md` defines the format and rules for human-authored tasks.
- `how-to-write-features.md` defines the format and rules for human-authored features.
- `how-to-write-episodes.md` defines the format and rules for human-authored episodes.
- `how-to-write-research.md` defines the format and rules for a research or study series and its decision records.
- `common/01-universal-rules.md` defines scope, clarification, safety, anti-hallucination, privacy-boundary, risky-operations, and output rules.
- `flavors/01-semantic-sort-naming.md` defines the canonical semantic-sort naming rules.
- `flavors/02-cpp-conventions.md` applies naming and compilation rules when a project targets C++.
- `capabilities/artifacts/` and `capabilities/execution/` contain the optional capability conventions, loaded only for a task that touches one.
- `features/02-project-pages.md` and `features/03-formal-rules-cycle.md` define shared feature specifications.
- `episodes/01-episode-template.md` and `episodes/02-episode-plan.md` provide shared episode templates.
- `prose/` contains the operational prompts for the prose pipeline; they load only when that pipeline runs.

## Project-Specific Prompts (`prompts/`)

- `10-project.md` (and `20-deviations.md` when used) defines project-local rules, structure declarations, and anchored overrides.
- `common/03-glossary.md` defines project terminology and protocol concepts; it is a reference, loaded when a term's meaning decides the work.
- `features/` contains project-specific feature requirements.
- `tasks/` contains project-specific task definitions.
- `episodes/` contains project-specific episode work orders.

## Loading Rules

- Always load the authoritative project-rule files listed in `common.in/prompts/02-workflow.md`.
- The numeric prefixes in the filenames mark the load order defined there.
- Load only feature or task files explicitly referenced by the current task or by a directly referenced dependency.
- Load the capability conventions, the glossary, and tool rules only when the task needs them.
- Load a `prose/` prompt only when running that stage of the prose pipeline.

## Canonical Files

The following filenames are canonical and must not be renamed or duplicated without an explicit task:

- `01-contract.md`
- `02-workflow.md`
- `03-conventions.md`
- `how-to-write-tasks.md`
- `how-to-write-features.md`
- `how-to-write-episodes.md`
- `how-to-write-research.md`
- `common/01-universal-rules.md`
- `common/03-glossary.md`
- `flavors/01-semantic-sort-naming.md`
- `flavors/02-cpp-conventions.md`
- `capabilities/artifacts/01-generated-documentation.md`
- `capabilities/artifacts/02-version-information.md`
- `capabilities/artifacts/03-generated-data-products.md`
- `capabilities/artifacts/04-release-and-publishing.md`
- `capabilities/artifacts/05-pinned-dependencies.md`
- `capabilities/execution/06-execution-boundary.md`
- `capabilities/execution/07-session-log.md`
- `capabilities/execution/08-delegation-authority.md`
- `capabilities/execution/09-failure-attribution.md`
- `prose/README.md`
- `prose/01-prose-scoring.md`
- `prose/02-prose-improvement.md`
- `prose/03-prose-supervision.md`
