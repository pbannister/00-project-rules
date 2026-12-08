# Object index — where each object family lives, and whether to reorganize `prompts/`

This index is for the maintainer of the prompt corpus, who must look up an object family or decide whether to reorganize `prompts/`.
Status: analysis.
Written after the object model was derived from the prompt corpus in `08-language-krank` (`dataflow.in/object-model.json`, `documents/12-object-model.md`).

## The question

Does the object model suggest a directory organization for `prompts/`?

## The current axes

The tree is organized by **authority** (which file governs) and **applicability** (when a file is loaded), the two axes of the authority table in `01-contract.md`:

- root — the contract, the workflow, and the conventions (always loaded);
- `common/` — global failure-prevention rules (always loaded);
- `capabilities/` — optional conventions, loaded only for a task that touches one;
- `flavors/` — language naming and formatting conventions;
- `features/` — feature requirements (a precedence class, one rank in the authority table);
- `episodes/` — episode templates;
- `how-to-write-*` — authoring guides, which are conventions for the human.

The **object model** is the set of object types the prompt corpus defines.
It gives a **content** axis: what a file is about.
It cuts across these directories.

## Where the objects live

An **object family** is one group of related types in that set.
Paths in the Files column are relative to `prompts/`; `records/README.md` is at the repository root.

| Object family | Files |
|---|---|
| Governance: rule, precedence, override, feature, requirement | `01-contract.md`, `features/`, `how-to-write-features.md` |
| Work: task, operation, path, plan, acceptance, verification | `01-contract.md`, `02-workflow.md`, `how-to-write-tasks.md` |
| Episodes: episode, phase | `episodes/`, `how-to-write-episodes.md` |
| Records and release: record, incident, commit, branch, tag, version, release, changelog, lock | `02-workflow.md`, `capabilities/artifacts/02-version-information.md`, `capabilities/artifacts/04-release-and-publishing.md`, `records/README.md` |
| Artifacts and pipeline: document, stage, work_product, dataset, provenance | `capabilities/artifacts/01-generated-documentation.md`, `capabilities/artifacts/03-generated-data-products.md`, `capabilities/artifacts/05-pinned-dependencies.md` |
| Execution: agent, sandbox, boundary, credential, session, goal, delegation, failure, layer | `capabilities/execution/06-execution-boundary.md` through `capabilities/execution/09-failure-attribution.md` |
| Paths and pages: path, directory, page, page_set, nav, dashboard | `03-conventions.md`, `flavors/01-semantic-sort-naming.md`, `features/02-project-pages.md` |
| Discourse: ambiguity, assumption, delta, untrusted content, privacy, risk | `common/01-universal-rules.md`, `01-contract.md` |
| No object: glossary, orientation | `common/03-glossary.md` (project-local), `README.md` |

The glossary is a project-local file, not a file in this repository.
Each project carries its own `prompts/common/03-glossary.md`.

## Verdict: an index, not a reorganization

An adopter is a project that pins a versioned bundle in `rules.lock` and imports it into `common.in/`.
Importing unpacks the shared files under `common.in/`, keeping `prompts/` solely for project-specific files.

- The contract is multi-object by design (governance, work, paths, output, safety); splitting it by object would fragment the authority the contract exists to establish.
- The authoritative-file rule makes one file the owner of a precedence class.
  The first question a reader asks is "which file governs?", not "where are paths defined?".
- A move is a breaking change: `MANIFEST`, `rules.lock` digests, every project's `common.in/` paths, every reference, and the loader depend on the path.
- The object-first index (this document) adds no file moves.
  It answers one lookup faster: start from an object name, and the table above gives its files.

## The one split

Status: done in `2026-11-06.1` (breaking).

`capabilities/` mixed two families:

- artifacts and pipeline: `01` generated documentation, `02` version, `03` data products, `04` release, `05` pinned dependencies;
- execution: `06` boundary, `07` session, `08` delegation, `09` failure.

`2026-11-06.1` split `capabilities/` into `capabilities/artifacts/` and `capabilities/execution/`.
The split is the only directory change the content axis argues for.
The split was a migration, not a rename.
`2026-11-06.1` updated every shared reference to the moved paths (`releases/v2026-11-06.1.md`).
Each adopter updates its own `rules.lock` when it re-imports.

## Recommendation

1. Keep the current directories; the split above is the one exception.
2. Keep this index current as files and objects change.
3. Do not move the glossary: it is descriptive, but the workflow loads it as a reference, and a project's `prompts/` is where the loader looks.
