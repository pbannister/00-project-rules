# README for tests

- `scripts/tests-run.sh` imports the pinned shared bundle into `common.in/` when
  needed, runs every `tests/*.sh` and `common.in/tests/*.sh` in lexical order by
  basename, runs them all even when one fails, and reports a `PASS`/`FAIL`
  summary; it exits nonzero when any test failed.
- Tests are numbered in reserved bands, so lexical order is execution order and
  areas do not collide:
    - `00`–`09` — repository plumbing, the site build, and prompt-contract validation.
    - `10`–`19` — readers and parsers.
    - `20`–`29` — locators and resolution.
    - `30`–`49` — containers and formats.
    - `50`–`59` — live-state.
    - `60`–`79` — command-line and integration.
    - `80`–`99` — lifecycle and release.
- Shared helpers live in `common.in/tests/lib/test_helpers.sh` (reached from
  project tests via the thin `tests/lib/test_helpers.sh` delegate), are sourced
  by a test, and are never executed by the runner.
- Tool-gated tests skip with `skip_unless_tool <tool>` (from
  `tests/lib/test_helpers.sh`) and the standard `SKIP: missing tool: ...`
  message.
- Test tiers are defined in `common.in/prompts/02-workflow.md` §4.1: portable,
  tool-gated, and live-state.
- A test never touches the real system: sandbox `HOME` and XDG paths into a
  temporary directory, serve HTTP on `127.0.0.1`, and use no outside network.
- A test that changes live state does not belong in `make test`.
- `common.in/tests/09-prompt-contract.sh` validates the prompt corpus; `common.in/tests/10-prompt-validator.sh` is its adversarial corpus, injecting malformed fixtures and asserting each is rejected. `tests/11-release-install.sh` exercises the packaging and installer scripts hermetically, including the refusals. `tests/12-status.sh` checks the orientation command `scripts/status.sh`. `common.in/tests/13-corpus-coverage.sh` requires every numbered check in the validator to have a fixture in the adversarial corpus. `tests/14-context-budget.sh` checks that the always-loaded context stays inside the budget `common.in/prompts/02-workflow.md` declares.
- `common.in/tests/10-prompt-validator.sh` declares the check each rejection exercises; `common.in/tests/13-corpus-coverage.sh` keeps the two in step, so a new check cannot land without a case that exercises it.
- Behavioral evaluation of a real agent lives in `common.in/evals/` (and optional project-local `evals/`), not here: it is non-deterministic, needs a model, and is scored by hand.
- Keep spec-derived sample inputs in `dataflow.in/` and use them as fixtures.

## Canonical Files

The following filenames are canonical and must not be renamed or duplicated without an explicit task:

- `lib/test_helpers.sh`

## Extending the Helpers

`common.in/tests/lib/test_helpers.sh` is imported from the shared bundle: it
provides `skip_test`, `skip_unless_tool`, `fail_test`, and `pass_test`, and the
shared tests rely on `skip_unless_tool`. A project's `tests/lib/test_helpers.sh`
is a small tracked shim that delegates to it.

A project that needs more puts it in `tests/lib/project_helpers.sh`, which is
project-owned and tracked in the project. The shared helper sources it when
present, so the additions survive every rules upgrade.

An extension is sourced with `PROJECT_ROOT` already exported: read the
repository root from it. Do not re-derive the root from `$0` — `$0` is the
calling test's path, one level below the root for a test under `tests/` but two
for a shared test under `common.in/tests/`, so a `$0`-relative derivation
silently points inside `common.in/` the moment a shared test sources the file.
