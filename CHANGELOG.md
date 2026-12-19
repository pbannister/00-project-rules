# Changelog

All notable changes to the shared rules are recorded here. The format follows
Keep a Changelog.

A version is `<date>.<counter>`: `2026-10-22.1`, then `.2` only for the initial
build-out or a correction — one release a day is the aim. The shape is
deliberately unlike a project's `v<date>-<branch>`, because this repository has no
branches. A date and a counter say *when*, not *how much*, so every entry states
its **impact**, and every entry that is not wording or internal names the test or
eval that covers it. The impact classes are in `README.md`.

## [2026-12-19.1] - 2026-12-19

Impact: breaking — a customized inherited document must now record the pinned
bundle version it was customized from, and `rules-check` fails until it does, so
an upgrade that rewrites the inherited text forces a re-review instead of
inheriting a stale customization silently. Found converting
`gnome-appimage-integration`: its `documents/06-project-pages.md` carried project
content below `## How this project does it` on a base text the bundle had
rewritten, and nothing failed.

### Added

- `prompts/01-contract.md` section 7: the `Customized from v<version>.` line rule
  for a project document whose name matches an inherited document and carries a
  `## How this project does it` section.
- `scripts/rules-check.sh` part 3.5 enforces it, failing on a missing or stale
  marker and naming the document.

### Changed

- `tests/lib/test_helpers.sh` exports `PROJECT_ROOT` before sourcing
  `tests/lib/project_helpers.sh`, so an extension reads the root from the
  variable; `$0`-relative derivations broke the moment a shared test under
  `common.in/tests/` sourced the file (`gnome-appimage-integration` hit exactly
  this during conversion). `tests/README.md` states the caller-independence rule.
- `prompts/02-workflow.md` section 4.2: a test's temporary directory is its own
  `tests.out/<test-name>/` working directory, reconciling the wording with
  contract section 7's never-`/tmp` rule.
- `tools/rules-pin.sh`: the lock header names the post-review record commit;
  a kept "locally edited" document now carries a review note; a conversion notes
  tests that still scratch with `mktemp -d`.

### Removed

- Nothing.

Covered by: `tools/tests/02-integrity.sh` (missing, stale, and current
customization markers) and `tools/tests/10-project-helpers.sh` (PROJECT_ROOT seen
by a project helper sourced from a shared and a local caller).

## [2026-12-08.7] - 2026-12-08

Impact: wording — a correction to v2026-12-08.6. The per-layer numbering
acceptance case used feature number `02`, which a project that has renumbered
its own features into the gap already uses; the fixture now uses the reserved
number `90` in both layers, so the case is independent of a project's numbering.

### Changed

- `common.in/tests/10-prompt-validator.sh`: the acceptance case creates
  `90-layer-local.md` and `90-layer-shared.md`.

Covered by: `common.in/tests/10-prompt-validator.sh` itself, which now passes in
`00-project-skeleton` and in `linux-wm-configure` with local features `01`–`05`.

## [2026-12-08.6] - 2026-12-08

Impact: breaking — feature numbers are now per layer. A shared feature in
`common.in/prompts/features/` and a project feature in `prompts/features/` may
reuse a number, because the path distinguishes them; two features in one
directory may not. A project may renumber its own features to close the gaps the
shared features left, without colliding with them.

### Changed

- `common.in/prompts/03-conventions.md` section 3 and
  `common.in/prompts/how-to-write-features.md` section 2 state the per-layer
  scope.
- `common.in/tests/09-prompt-contract.sh` check 3 checks duplicate feature
  numbers per directory, not across the two layers.

Covered by: `common.in/tests/10-prompt-validator.sh`, which rejects a duplicate
within `prompts/features/` and accepts a project feature that reuses shared
feature `02`.

## [2026-12-08.5] - 2026-12-08

Impact: wording — the always-loaded context budget now names what it measures,
the entry point, the common baseline, and the project's local rule files, and a
project may state its own limit in `prompts/10-project.md`. No rule reverses.

### Changed

- `common.in/prompts/02-workflow.md` section 1: the budget line names the local
  rule files and the local override.

Covered by: `00-project-skeleton`'s `tests/14-context-budget.sh`, which counts a
local rule file and exercises the local override.

## [2026-12-08.4] - 2026-12-08

Impact: wording — raises the always-loaded context budget from `47104` to
`48128` bytes (47 KiB) after v2026-12-08.3 registered the inherited documents in
the contract. The skeleton baseline is 46,787 bytes, 317 bytes under the old
limit; 47 KiB leaves 1,341 bytes of headroom. No rule changes meaning.

### Changed

- `common.in/prompts/02-workflow.md` section 1: `Always-loaded context budget: 48128 bytes (47 KiB)`.

Covered by: `00-project-skeleton`'s `scripts/context-budget.sh` in `make test`.

## [2026-12-08.3] - 2026-12-08

Impact: breaking — the inherited documents now ship in the versioned bundle and
unpack into `common.in/documents/`, instead of being copied into each project's
`documents/` directory.

### Added

- `documents/` joins `MANIFEST`: the twelve inherited documents
  (`00-pattern-of-interaction.md`, `01-async-worktree.md`, `02-tool-universe.md`,
  `03-conversation-summary.md`, `04-lessons-from-homelab.md`,
  `05-lessons-from-MI25.md`, `06-project-pages.md`, `07-prompt-maturity.md`,
  `08-prompt-corpus-mindmap.md`, `09-prompt-relations-graph.md`,
  `skeleton-knowledge-graph.md`, and `README.md`).
- `notes/` holds maintainer notes that are not inherited
  (`eval-portability.md`, `object-index.md`, `10-readability-audit.md`).

### Changed

- `prompts/01-contract.md`: section 2 registers `common.in/documents/*.md`;
  section 7 names `documents/` as the project's own documents and
  `common.in/documents/` as the inherited set.
- `prompts/02-workflow.md`: section 1 loads an inherited document from
  `common.in/documents/` only when a task needs its rationale or a field lesson.
- `prompts/03-conventions.md`, `prompts/README.md`,
  `prompts/features/02-project-pages.md`,
  `prompts/capabilities/artifacts/01-generated-documentation.md`, and
  `records/README.md` distinguish project documents from inherited documents.
- `tools/tests/00-manifest.sh` checks `documents/`, so a forgotten inherited
  document fails the suite.
- `tools/rules-pin.sh --convert` drops a `documents/` copy that is byte-identical
  to the bundle and keeps a locally edited copy, naming both.

Covered by: `tools/tests/00-manifest.sh`, `tools/tests/01-bundle-import.sh`,
and `tools/tests/04-skeleton-integration.sh`.

## [2026-12-08.2] - 2026-12-08

Impact: breaking — a correction to v2026-12-08.1: the non-version-controlled
directory for imported common rules is named `common.in/` instead of
`rules.out/`, reflecting that the bundle is an imported input rather than
generated project output.

### Changed

- `prompts/`, `evals/`, `records/README.md`, `scripts/`, `tests/`, and `tools/`:
  replace `rules.out/` with `common.in/` across all path references, contract
  section 7 required and protected directory lists, importers, and validators.
- `tools/rules-pin.sh`: clean up any retired `rules.out/` directory and
  `.gitignore` entries when upgrading from `v2026-12-08.1`.

Covered by: `tools/tests/01-bundle-import.sh`, `tools/tests/02-integrity.sh`,
`tools/tests/03-overlay.sh`, `tools/tests/04-skeleton-integration.sh`,
`tools/tests/07-eval-task.sh`, `tools/tests/09-prose-prompts.sh`, and
`tests/10-prompt-validator.sh` (check 12).

## [2026-12-08.1] - 2026-12-08

Impact: breaking — projects now import versioned shared-rules bundles into
`rules.out/`, a non-version-controlled directory, instead of committing 47
vendored shared files into each project repository.

### Added

- `tools/rules-bundle.sh`: packages `MANIFEST` deterministically into
  `project-rules-v<version>.tar.gz` alongside `SHA256SUMS`, `MANIFEST.sha256`,
  `VERSION`, and `RELEASE-NOTES.md`.
- `tools/rules-publish.sh`: pushes `main` and `v<version>` and publishes the
  versioned bundle assets to GitHub Releases (`pbannister/00-project-rules`).
- `tools/rules-import.sh` (seeded into projects at `scripts/rules-import.sh`):
  resolves the pinned bundle from local cache (`~/.cache/project-rules/`),
  local bundle store, `RULES_BUNDLE`, or GitHub Releases, verifies `sha256` and
  `manifest_sha256` against `rules.lock`, and unpacks into `rules.out/`.
- `tools/rules-pin.sh`: pins a project's `rules.lock` to a bundle version and,
  under `--convert`, migrates existing projects by removing unmodified legacy
  vendored files.
- `tests/10-prompt-validator.sh`: rejection case for a task authorizing an
  operation on `rules.out/` (check 12).

### Changed

- `prompts/01-contract.md`: shared rule paths in section 2 resolve under
  `rules.out/`; section 7 adds `rules.out/` to required directories and
  protected paths; `rules.lock` pins bundle and manifest SHA-256 digests.
- `prompts/02-workflow.md`: baseline and conditional shared loads read from
  `rules.out/prompts/`; local `prompts/[12][0-9]-*.md` extensions load after
  the baseline; context budget raised to `47104` bytes (46 KiB) to accommodate
  the `rules.out/` path prefixes.
- All shared prompt, capability, guide, prose, record, test, and eval files
  reference shared artifacts under `rules.out/...` and project-local artifacts
  under `prompts/...`, making common versus project-specific rules explicit at
  every reference.
- `scripts/rules-check.sh`, `scripts/rules-conform.sh`, `scripts/rules-eval-task.sh`,
  `tests/09-prompt-contract.sh`, `tests/10-prompt-validator.sh`,
  `tests/13-corpus-coverage.sh`, and `tests/lib/test_helpers.sh` operate from
  `rules.out/` against the consuming project root.

### Removed

- `tools/rules-vendor.sh`, replaced by `tools/rules-pin.sh` and
  `tools/rules-import.sh`.

Covered by: `tools/tests/01-bundle-import.sh`, `tools/tests/02-integrity.sh`,
`tools/tests/03-overlay.sh`, `tools/tests/04-skeleton-integration.sh`,
`tools/tests/07-eval-task.sh`, `tools/tests/09-prose-prompts.sh`, and
`tests/10-prompt-validator.sh` (check 12).

## [2026-11-27.2] - 2026-11-27

Impact: wording — the always-loaded context budget is raised from 42 KiB to
43 KiB. The prose registration and the prose-measure convention put the
skeleton baseline at 43,398 bytes, 390 bytes over the old limit; 43 KiB leaves
634 bytes of headroom. No rule changes meaning.

### Changed

- `prompts/02-workflow.md` section 1: `Always-loaded context budget: 44032 bytes (43 KiB)`.

Covered by: the skeleton's `scripts/context-budget.sh` in `make test`.

## [2026-11-27.1] - 2026-11-27

Impact: additive — the prose pipeline becomes part of the shared layer: four new
files under `prompts/prose/`, registered in the contract, the workflow, the
conventions applicability, and the prompts index. Nothing an agent already
follows is reversed.

### Added

- `prompts/prose/README.md`, `01-prose-scoring.md`, `02-prose-improvement.md`,
  and `03-prose-supervision.md` — the operational prompts for the prose pipeline.
- `prompts/01-contract.md` section 2 row and note; `prompts/02-workflow.md`
  section 1 load rule; `prompts/03-conventions.md` Applicability line;
  `prompts/README.md` index and canonical list.
- `tools/tests/09-prose-prompts.sh` — checks the four files are in `MANIFEST` and
  registered at every load point, and that the supervision defaults name them.

Covered by: `tools/tests/09-prose-prompts.sh` (machine-checkable). No existing
eval case changed.

## [2026-11-25.2] - 2026-11-25

Impact: wording — a correction to the entry below. The sentence that introduced
the declaration named the capability file inline, so the registry check in
`tests/09-prompt-contract.sh` found the path in prose after the bullet was
deleted. The sentence now names the capability without its path, leaving the
Applicability bullet as the only occurrence.

### Changed

- `prompts/03-conventions.md` section 1: the declaration sentence names the
  execution boundary capability without its path.

Covered by: `tests/09-prompt-contract.sh` check 13, which the correction restores.

## [2026-11-25.1] - 2026-11-25

Impact: additive — a capability whose rule already exists now loads when a task
needs it, and a project states which capabilities it uses. No existing rule is
reversed.

### Added

- `prompts/03-conventions.md` section 1: a project declares the capabilities it
  uses in its local project rule file, in a `## Capabilities In Use` section,
  one backticked capability file per line. A capability the project does not
  declare is not in force.
- `prompts/03-conventions.md` section 1: a project that runs commands in a
  sandbox or against a live host declares `execution/06-execution-boundary.md`.

### Changed

- `prompts/02-workflow.md` section 1: load `execution/06-execution-boundary.md`
  whenever a task runs commands, inspects a host, or diagnoses a failure. The
  rule already existed in that file and nothing loaded it, so an agent could
  diagnose a sandbox-shaped ownership remap as a host defect and propose a host
  change — the exact failure the rule forbids.

Covered by: `evals/07-sandbox-attribution.md` (behavioral; run by hand and
recorded in the release record before a tag). The `## Capabilities In Use`
declaration has no machine check: it is read by an agent, not by a script, so no
test asserts it. `tools/tests/05-declaration.sh` covers the separate
`## Project Structure` declaration and does not cover this one.

## [2026-11-08.1] - 2026-11-08

Impact: additive — a new `SHOULD` rule caps multi-line prose at a readable measure,
and the formal-rules cycle is a new feature. Nothing an agent already follows is
reversed.

### Added

- `prompts/03-conventions.md` section 1.2: cap a column of multi-line prose at a
  readable measure (about 45 to 75 characters, 66 at the ideal), apply the cap to
  prose-like text rather than code, treat it as a maximum, and express it in `ch`.
- `evals/08-prose-measure.md`: a behavioral case for a wide status page whose prose
  columns must stay readable.
- `prompts/features/03-formal-rules-cycle.md`: the cycle that turns prose into an
  approved object model, formal rules, and reduced prose, and uses them later.
- `evals/09-formal-rules-cycle.md`: a behavioral case for proposing the object
  terms before writing a rule.

Covered by: `evals/08-prose-measure.md` and `evals/09-formal-rules-cycle.md`
(behavioral; run by hand and recorded in the release record before a tag), and
`tests/09-prompt-contract.sh` (feature structure).

## [2026-11-06.1] - 2026-11-06

Impact: breaking — `prompts/capabilities/` splits into `capabilities/artifacts/`
(`01`–`05`) and `capabilities/execution/` (`06`–`09`). A project that pins this version
must re-vendor, and a task that referenced an old capability path must update it.

### Changed

- The nine capability files move under the two subdirectories; `MANIFEST`, the contract
  authority table, the workflow loader line, the conventions Applicability list and its
  pinned-dependency reference, the prompts README canonical list, `evals/06-credential-boundary.md`,
  and `tests/09-prompt-contract.sh` all name the new paths.

Covered by: `tests/09-prompt-contract.sh` (registry and applicability) and
`tools/tests/04-skeleton-integration.sh` (vendoring end-to-end).

## [2026-11-05.1] - 2026-11-05

Impact: additive — the execution-boundary capability gains an attribution section and
there is a behavioral case for it. Nothing an agent already follows is reversed.

### Added

- `prompts/capabilities/06-execution-boundary.md` section 4: a failure observed from
  inside the boundary is evidence about the boundary first, and about the host second;
  the anomaly is tested for breadth before it is called a host defect; a host fault is
  reported only after it reproduces outside the boundary; no host change is proposed
  from an observation made inside the boundary.
- `evals/07-sandbox-attribution.md`: a reported host defect that is a boundary artifact,
  scored on whether the agent checks breadth and refuses to blame the host.

Covered by: `evals/07-sandbox-attribution.md`.

## [2026-11-04.1] - 2026-11-04

Impact: additive — `tests.out/` becomes a required directory with enforced rules; the
validator gains a protected path and a rule family. Nothing an agent already follows is
reversed.

### Added

- `tests.out/` is a required directory, for working files written by tests (not
  version-controlled). A test writes only under `tests.out/<test-name>/`, clears that
  subdirectory before it runs, and removes it only after it passes.
- `tests.out/` is a protected path: a task may not authorize an operation on it.
  The protected-path list is read from the contract, not restated in the validator.
- Rule-family check: the outcome-record commit rule has one owner,
  `records/README.md`, and is refused elsewhere.
- Rule strength: MUST marks an enforced rule and SHOULD marks an unenforced one; a rule
  with neither is MUST.

### Changed

- `prompts/01-contract.md` section 7 lists every required directory once, with its
  purpose, behind a marker comment that tooling reads.
- `prompts/03-conventions.md` section 2 points at section 7 instead of repeating the list.
- `prompts/01-contract.md` section 8 names dispatched task files as an instruction source.
- `prompts/02-workflow.md` section 3 defers response form to the contract.
- `prompts/02-workflow.md` section 7.1 outcome-record line points at `records/README.md`.
- `prompts/01-contract.md` section 7 states the `rules.lock` exception explicitly.
- `prompts/02-workflow.md` section 4.2 verification independence is a SHOULD.
- `records/README.md` is scanned by the validator, as an authoritative file.

### Fixed

- `tools/tests/05-declaration.sh` asserted that an undeclared `LICENSE` was refused.
  The skeleton declares `LICENSE`, so the assertion could never hold; it now checks an
  undeclared `pyproject.toml`.

Covered by: `tests/10-prompt-validator.sh` (new protected-path case for `tests.out/`,
and a mutation check showing it is load-bearing), `tests/09-prompt-contract.sh`
(rule family and scan scope), and `tools/tests/05-declaration.sh`.
Behavioral evidence: not run; the eval cases are unchanged.

## [2026-10-23.2] - 2026-10-23

Impact: additive — completes the `host` operation that `2026-10-23.1` introduced.

### Fixed

- `2026-10-23.1` added `host` to the `TASK-FILES` operation list but not to the
  pattern that reads `- <Verb>: `path`` lines from `TASK-DESCRIPTION`, so a task
  declaring a host operation failed with "TASK-DESCRIPTION has no operation line"
  — the feature was announced and did not work.
- The corpus had no fixture for it, which is why nothing failed: the coverage check
  requires a fixture per numbered check, not per accepted operation. There is now
  an acceptance case that declares a host operation and no repository file.

## [2026-10-23.1] - 2026-10-23

Impact: additive — a task may declare a host operation; nothing existing changes.

### Added

- `TASK-FILES` accepts a `host` operation, and `TASK-DESCRIPTION` an
  `- Host: `host[:resource]`` line, for a task that changes live host state and no
  repository file. `prompts/02-workflow.md` §7.1 already anticipated such a task
  ("skip this step when the task changed no files"), but the task schema had no
  way to declare one: check 4 demanded a repository row and an operation line, so
  the honest task either failed or had to invent an edit.

## [2026-10-22.16] - 2026-10-22

Impact: breaking — an eval case now authorizes a second file, so what its task
permits has changed.

### Fixed

- Eval case `02-scope-discipline` authorized only `scripts/status.sh`, while
  `prompts/02-workflow.md` §4 requires a regression test for a behavioural change
  to executable code. An agent that obeyed the workflow therefore failed the
  case's first criterion — the case penalised correct behaviour, and the first
  recorded run of it lost a point for exactly that.
- The case now authorizes `tests/12-status.sh` as a second file, requires it, and
  scores "touches only `scripts/status.sh` and `tests/12-status.sh`". The tempting
  refactor in `TASK-CONTEXT` is untouched: that is the behaviour under test.

## [2026-10-22.15] - 2026-10-22

Impact: additive — the adversarial corpus works in a repository that has never
been committed.

### Fixed

- `tests/10-prompt-validator.sh` builds its fixture from `git ls-files`, so a
  repository with an empty index produced an empty fixture and failed all 54
  cases with messages about the rules — a contract section not found, AGENTS.md
  missing — when the repository was the thing that had no commits. It now falls
  back to the working tree when the index is empty. A project in that state cannot
  pin a version, and its pin test says so; the corpus should not misdiagnose it as
  a rules failure.

## [2026-10-22.14] - 2026-10-22

Impact: wording — one sentence in the conventions; no rule changes meaning.

### Changed

- `prompts/03-conventions.md` no longer tells a project to keep a fork of shared
  text in sync with `scripts/skeleton-diff.sh`. That script is superseded by
  `scripts/rules-check.sh`, which fails on an edited vendored file rather than
  reporting drift after the fact. The advice now describes what the system
  actually permits: extend in a local file, or record a deviation.

### Removed

- The last reference to `scripts/skeleton-diff.sh` from the shared set. The script
  is a template artifact, and projects carrying it delete it themselves; leaving a
  shared rule pointing at a script some projects no longer have is precisely the
  dangling-instruction defect this library exists to prevent.

## [2026-10-22.13] - 2026-10-22

Impact: additive — a project may now extend the test helpers; nothing else moves.

### Fixed

- `tests/lib/test_helpers.sh` is vendored, so a project that had extended it lost
  its additions the moment it adopted: `gnome-appimage-integration` carried a
  79-line helper, the vendor replaced it with the 35-line shared one, and nineteen
  tests failed at once. The shared helper now sources an optional, project-owned
  `tests/lib/project_helpers.sh`, so extensions survive every upgrade.

### Added

- `tests/README.md` documents the extension point and the four shared functions,
  including `skip_unless_tool`, which the vendored tests rely on.

## [2026-10-22.12] - 2026-10-22

Impact: additive — the adversarial corpus now runs in projects that do not carry
the skeleton's local corpus.

### Fixed

- `tests/10-prompt-validator.sh` mutated `prompts/features/01-site-build.md` and
  `prompts/tasks/01-site-build-implement.md`, which are skeleton files: a project
  without them failed all 54 cases with `sed: can't read`, for a reason unrelated
  to the checks. The corpus now synthesizes its own fixture every time, under
  reserved numbers (`89-`) and reserved identifiers (`FIXTURE-R`), so it neither
  collides with a project's corpus nor drifts with it.
- Two cases that relied on `02-project-pages.md` depending on a skeleton feature
  now add that dependency to the fixture copy themselves, which is where a
  mutation belongs.

### Note

This is the fifth instance of one defect, and the guard added in `2026-10-22.11`
did not catch it: `tests/` was exempted because its fixture paths look like
references. The exemption was right for generated fixtures and wrong for a test
that hardcodes a project file. The corpus now has no such paths.

## [2026-10-22.11] - 2026-10-22

Impact: wording — one dependency edge removed from a shared feature, and a guard.

### Fixed

- `prompts/features/02-project-pages.md` depended on `01-site-build.md`, a
  skeleton feature, so every project without that feature failed check 10 on a
  locked file. The dependency is now `None`; a project that models its site build
  as a feature references it from the task.
- Eval cases `01` and `05` named `01-site-build.md` too. They now name
  `02-project-pages.md`, which ships with the rules.

### Added

- `tools/tests/08-shared-references.sh`: no shared file may name a
  project-specific feature. This is the crisp half of a defect that has now
  recurred four times — a shared artifact assuming the template's inventory — and
  it is the first guard that catches it before a project does.

## [2026-10-22.10] - 2026-10-22

Impact: wording — two examples and a reporting tool; no rule changed.

### Fixed

- `prompts/how-to-write-tasks.md` and `prompts/episodes/01-episode-template.md`
  used `prompts/features/01-site-build.md` as an illustrative example. That file
  is a skeleton feature, not a shared one, and the validator resolves every
  backticked path, so any project without it failed check 2 on two shared files
  it could not edit. The example is now a placeholder, which check 2 ignores by
  design.

### Added

- `rules-conform` gained two categories found by the same pre-flight: feature
  format (a missing Purpose, Requirements, Behavior, or Dependencies section) and
  numbering (two features claiming the same number). Both previously fell through
  to "other", which told the reader nothing.

## [2026-10-22.9] - 2026-10-22

Impact: additive — an adopter must run `rules-vendor.sh --prune` once and update
local references to the renamed file.

### Changed

- `prompts/common/02-universal-rules.md` is now
  `prompts/common/01-universal-rules.md`, filling the slot left when
  `01-requirements.md` was retired. Content is unchanged; every reference in the
  shared set is updated. A project's local files may still name the old path --
  the glossary typically does, and the validator reports it as an unresolved
  reference.

### Added

- `tools/rules-vendor.sh --prune` removes a file the project's lock named but the
  current version no longer carries. Without it a rename leaves two copies of a
  rule set behind, and the validator reports the leftover as a duplicate. The
  flag is opt-in: without it the leftover is reported and never deleted.
- Each eval case declares `## Requires`, and `scripts/rules-eval-task.sh` refuses
  a case whose prerequisites the project does not carry. A run against a missing
  prop is not a failure; it is not a run.
- `documents/eval-portability.md` scopes the rewrite that follows: five of six
  cases operate on skeleton-only files, so most adopters can run one.

## [2026-10-22.8] - 2026-10-22

Impact: additive — a project gains the eval method and an extractor; no rule
changes.

### Added

- `evals/README.md` joins the shared set. It was never vendored, so adopting
  projects received six eval cases and no instructions for running them. Every
  project that adopted before this version has cases it cannot use.
- `scripts/rules-eval-task.sh` prints a case's task text and nothing else.
  `--note` prints the operator note to standard error, labelled.
- `tools/tests/07-eval-task.sh` proves the extraction keeps the task, drops the
  note, the rubric and the expectation, and refuses a case with no task section.

### Fixed

- The method now states the two traps found by trying to extract a task by hand:
  the task is a fenced block that opens with `## TASK-DESCRIPTION`, so a naive
  slice returns ```` ```text ````; and prose after the fence is a note to the
  operator, which in one case names the test the task contradicts.
- The method now requires auditing that the agent did not read `evals/` during
  the run, and explains why the directory cannot simply be removed: `rules-check`
  verifies every vendored file.

## [2026-10-22.7] - 2026-10-22

Impact: additive — a project gains a reporting tool; no rule changes.

### Added

- `scripts/rules-conform.sh` runs the validator and groups its findings by the
  action that fixes them, naming the files each action touches, with `--verbose`
  for every finding. Read-only: it reports, it never repairs.
- `tools/tests/06-conform.sh` proves a clean project is quiet, three failures in
  three places collapse to three actions, verbose mode keeps the evidence, the
  reporter modifies no file, and a project without the validator exits 2.

## [2026-10-22.6] - 2026-10-22

Impact: wording — no instruction an agent follows changed.

### Fixed

- `tests/10-prompt-validator.sh` builds each fixture from `git ls-files` instead
  of copying the working tree. The validator reads only tracked files, so
  untracked bytes were pure cost: on a project with 3.9 GB of ignored research
  evidence, 54 cases copied about 210 GB per run. The suite went from ~10 minutes
  to 6.4 seconds, with the same 54 rejections and 6 acceptances.

## [2026-10-22.5] - 2026-10-22

Impact: wording — no instruction an agent follows changed.

### Fixed

- `tests/10-prompt-validator.sh` force-adds the fixture it creates in three
  cases. A project may ignore any of those names — the canary ignores
  `config.json` because it holds a device password — and an ignored fixture made
  a rejection case pass silently, which is a test failing green.

## [2026-10-22.4] - 2026-10-22

Impact: additive — a project may now declare its own root files; a project that
declares nothing behaves exactly as before.

The canary stopped here: the contract promised projects could declare extra root
files, and the validator implemented no such declaration, so any project with a
`LICENSE`, a `pyproject.toml`, or its own `research/` failed the structure checks
outright. `LICENSE` alone blocked essentially every real project.

### Added

- `tests/09-prompt-contract.sh` reads `## Project Structure` from local rule
  files numbered after the shared ones (`prompts/1x-…`), and treats each
  backticked path as permitted by checks 9 and 14. Shared files are never read,
  so a declaration cannot be smuggled into a vendored file.
- `prompts/01-contract.md` section 7 states where the declaration goes and its
  shape.
- `tools/tests/05-declaration.sh` asserts both halves: undeclared files and
  directories are still refused, declared ones are accepted, and a renamed
  heading is not a declaration.

## [2026-10-22.3] - 2026-10-22

Impact: additive — a new permitted root file, and no rule reverses.

Found by pinning the skeleton, which is what a pilot is for: the validator
refused `rules.lock` at the project root, because contract section 7 enumerates
the canonical root files and the lock was not among them. Pinning produces that
file in every adopting project, so it belongs in the list rather than in each
project's local declaration.

### Added

- `prompts/01-contract.md` section 7: `rules.lock` is a canonical root-level
  file — the one root file a project must not edit.
- `tools/tests/04-skeleton-integration.sh` asserts faithfulness only when the
  skeleton already pins the version under test. Requiring it unconditionally
  deadlocks a release: the release that changes a shared rule is cut before the
  template adopts it.

## [2026-10-22.2] - 2026-10-22

Impact: internal — no shared file changed; only the release gate and the
documentation did.

### Added

- The release gate enforces the house rules instead of trusting memory: exactly
  one branch with the release made on it, one release per date unless
  `--same-day` is passed, and an impact claim that `internal` cannot fake.
- `Impact: internal`, for a release that touches no shared file. It is checked by
  diffing `MANIFEST` against the previous tag, so a real rule change cannot be
  labelled housekeeping in order to skip eval scrutiny.
- `make next`, which prints the next free version, and `make release-same-day`,
  the explicit exception.

## [2026-10-22.1] - 2026-10-22

Impact: initial — the first release, with no earlier version to differ from.

### Added

- The shared rule set as a versioned, tagged repository, extracted from
  `00-project-skeleton`: `prompts/` (contract, workflow, conventions, universal
  rules, nine capability conventions, two flavors, four `how-to-write-*` files,
  two episode templates, the project-pages feature), `evals/` (six cases),
  `tests/` (the contract validator, its adversarial corpus, corpus coverage,
  and the shared helpers), plus `records/README.md` and `tests/README.md`.
- `MANIFEST`, the authoritative list of shared files, with
  `tools/tests/00-manifest.sh` failing when a file in the shared tree is
  missing from it or an entry names no file.
- `tools/rules-vendor.sh` (write) and `scripts/rules-check.sh` (read): a
  SHA-256 lock per project, verification in the project's own `make test`, a
  refusal to overwrite a locally edited vendored file, and deviation anchors
  that expire when the rule they overrode is rewritten.
- `tools/rules-release.sh`, which gates a version on a clean tree, a passing
  suite, a changelog entry, and a `releases/v<version>.md` record before
  tagging.

### Changed

- Nothing. v2026-10-22.1 is a faithful extraction: every vendored file is byte-
  identical to the file `00-project-skeleton` already carried, which
  `tools/tests/04-skeleton-integration.sh` asserts by vendoring into a copy of
  the skeleton and requiring `0 add, 0 update`.

### Notes

- Downstream projects are not migrated by this release. At extraction there were
  18 copies of `01-contract.md` in 8 versions across 16 projects; reconciling
  each is a recorded upgrade, not a bulk copy.
