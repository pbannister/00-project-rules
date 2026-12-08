# Agent Entry Point

This file is the entry point for a coding agent working in this repository.
It is orientation only: it points at the authoritative files and defines no
rule of its own.

This repository owns the **shared** rules and publishes versioned bundles of
them. It is not a consuming project, and it does not hold a project's local
layer (glossary, feature and task indexes, `README.md`, `TODO.md`, site build).
Those live in `00-project-skeleton` and in each project, while a consuming
project unpacks a pinned bundle into its non-version-controlled `common.in/`
directory.

## Read First

- `README.md` — what this repository is, what is shared, and the bundle contract
  with a consuming project (`rules-bundle.sh`, `rules-publish.sh`, `rules-pin.sh`,
  `rules-import.sh`, `rules-check.sh`).
- `MANIFEST` — the authoritative list of files this repository owns and
  packages into each versioned bundle. A file in `prompts/`, `evals/`, or
  `tests/` that is not here is a defect; `tools/tests/00-manifest.sh` fails on
  one.
- `CHANGELOG.md` — why the current version differs from the last.
- `prompts/01-contract.md` — authority, precedence, and the file-system rules
  these shared rules impose (referencing `common.in/...` as seen by a consuming
  project).
- `prompts/02-workflow.md` — the execution sequence those rules define.
- `prompts/03-conventions.md` — the formatting, naming, and structure the
  shared rules impose, applied to this repository too.
- `prompts/how-to-write-tasks.md` — the task format those rules define.

## The Invariants

- **`MANIFEST` is the only list of shared files.** Adding a shared file means
  editing `MANIFEST` in the same change. `documents/` is checked by
  `tools/tests/00-manifest.sh`, so a forgotten inherited document is caught.
- **Shared rules and inherited documents are imported into `common.in/`, never
  version-controlled in each project.** A project commits only `rules.lock` and
  `scripts/rules-import.sh` (plus `common.in/.gitkeep`), keeping shared rules
  and documents cleanly separated from project-specific files in `prompts/`,
  `tests/`, `scripts/`, `evals/`, `documents/`, and `records/`.
- **Every imported file is cryptographically verified.** `rules-import.sh`
  checks both the bundle `sha256` and `manifest_sha256` against `rules.lock`
  before unpacking, and `common.in/scripts/rules-check.sh` verifies every file
  in `common.in/` on `make test`.
- **A project customizes by extending or anchored deviation.** Local rules live
  in `prompts/10-project.md`, and overrides live in `prompts/20-deviations.md`
  quoting a verbatim line from `common.in/...`.
- **A rule change ships with an eval or a test.** `tests/` holds the
  machine-checkable part and `evals/` the behavioral part; `CHANGELOG.md` names
  which one a version moved.
- **A release is a tag and a published bundle.** A project pins a released tag
  and bundle digest.
- **A version is `<date>.<counter>`.** The date is local, not UTC. `VERSION`
  holds `2026-12-08.3`; the tag adds the `v`, and the counter is one past the
  highest tag for that date. `make next` prints the next free one.
- **A tag here is deliberately not a project's tag.** A project releases an
  artifact with `v<date>-<branch>`; this repository has no branches, so its tags
  carry none. Do not unify the two shapes.
- **Branchless, one release a day.** One branch, and a release is made on it.
  The gate refuses a second branch, a detached HEAD, and a second tag on the
  same date unless `--same-day` is passed (initial build-out and corrections
  only).
- **Impact is stated, never inferred.** Each release record carries
  `Impact: initial|breaking|additive|wording|internal`, and `internal` is proved
  by diffing `MANIFEST` against the previous tag.

## Commands

- `make test` — `tools/rules-test.sh`: this repository's tests, including bundle
  determinism, loopback HTTP/cache import, legacy migration, and end-to-end
  skeleton validation.
- `make bundle` — `tools/rules-bundle.sh`: build the deterministic bundle into
  `bundles.out/v<version>/`.
- `make release` — `tools/rules-release.sh`: gates on a clean tree, a passing
  suite, a `releases/v<version>.md` record, and a changelog entry, then creates
  the annotated tag and builds the bundle.
- `make publish` — `tools/rules-publish.sh`: pushes `main` + `v<version>` and
  uploads the bundle assets to GitHub Releases.

## Boundaries

- `tests/09-prompt-contract.sh`, `tests/10-prompt-validator.sh`, and
  `tests/13-corpus-coverage.sh` validate a *complete project* with `common.in/`
  populated. `tools/tests/04-skeleton-integration.sh` runs them where they
  belong.
- This repository's own tests live in `tools/tests/`, not `tests/`, so that
  `tests/` stays exactly the bundled set.
