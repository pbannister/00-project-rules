# 00-project-rules

The shared rules, packaged and published as versioned bundles.
This repository is the single place a shared rule is authored.
A consuming project pins a version and bundle digest in `rules.lock` and imports the bundle into `common.in/`, a directory that is not version-controlled.

This replaces both copying `prompts/` out of `00-project-skeleton` and committing 47 vendored copies of the shared rules into every project repository.

## The two-layer model

| Layer | Lives in (consuming project) | Version-controlled in project? | Verified by |
|---|---|---|---|
| **Shared** — contract, workflow, conventions, universal rules, capabilities, flavors, `how-to-write-*`, episode templates, shared features, eval cases, record/test guides, validator, and inherited documents | `common.in/` (imported from `project-rules-v<version>.tar.gz`) | No (`rules.lock` pins version + SHA-256) | `scripts/rules-import.sh` + `common.in/scripts/rules-check.sh` |
| **Local** — `prompts/10-project.md`, `prompts/20-deviations.md`, glossary (`prompts/common/03-glossary.md`), project `features/`, `tasks/`, `episodes/`, `documents/`, `README.md`, `TODO.md`, `Makefile`, scripts, tests, site build | `prompts/`, `tests/`, `scripts/`, `documents/`, root | Yes | project review + `common.in/tests/09-prompt-contract.sh` |

The boundary rule: *if changing it in one project should change it everywhere, it is shared and lives in `common.in/`; if a project may legitimately differ, it is local and lives in the project's version-controlled tree.*

Path prefixes make this distinction immediate: `common.in/prompts/01-contract.md` is common, whereas `prompts/10-project.md` and `prompts/features/01-...` are project-specific.
The inherited documents follow the same rule: `common.in/documents/00-pattern-of-interaction.md` is common, whereas `documents/02-configuration-plan.md` is this project's own.

## The bundle lifecycle

Four scripts implement publishing, pinning, importing, and checking:

1. **Package & Publish** (`tools/rules-bundle.sh`, `tools/rules-release.sh`, `tools/rules-publish.sh` here) — packs `MANIFEST` deterministically into `project-rules-v<version>.tar.gz` alongside `SHA256SUMS`, `MANIFEST.sha256`, and `VERSION`, tags `v<version>`, and publishes the assets to GitHub Releases (`pbannister/00-project-rules`).
2. **Pin / Convert** (`tools/rules-pin.sh` here) — writes the 5-key `rules.lock` (`version`, `repository`, `asset`, `sha256`, `manifest_sha256`) in a project, installs `scripts/rules-import.sh` when needed, and populates `common.in/`. With `--convert`, it cleanly removes legacy in-tree vendored files after verifying none were locally modified, and drops an inherited document copy that is byte-identical to the bundle while keeping any copy the project edited.
3. **Import** (`scripts/rules-import.sh`, seeded into each project) — resolves `project-rules-v<version>.tar.gz` (from `RULES_BUNDLE`, `~/.cache/project-rules/`, `../00-project-rules/bundles.out/`, or GitHub Releases), verifies `sha256` and `manifest_sha256` against `rules.lock`, and unpacks the rules and inherited documents into `common.in/`. `make test` runs it automatically, so a fresh clone populates `common.in/` on first test run.
4. **Verify** (`common.in/scripts/rules-check.sh`, inside the bundle) — verifies `rules.lock`, every file's SHA-256 in `common.in/`, that `common.in/` is not version-controlled (except `common.in/.gitkeep`), that no local prompt restates shared text, and that every deviation anchor in `prompts/20-deviations.md` still matches live text.

```sh
make test        # run the suite + end-to-end skeleton integration
make release     # gate, tag v<version>, and build bundles.out/v<version>/
make publish     # push main + tag and upload bundle to GitHub Releases

sh tools/rules-pin.sh ~/work/some-project --dry-run            # preview upgrade
sh tools/rules-pin.sh ~/work/some-project                      # upgrade pin
sh tools/rules-pin.sh ~/work/old-project --convert --dry-run   # preview conversion
sh tools/rules-pin.sh ~/work/old-project --convert             # convert from vendoring
```

## Customizing without forking

A project has three moves; anything else is drift:

1. **Parameterize.** If a shared rule needs a project value, the shared rule reads a named slot and the project supplies the value.
2. **Extend.** Add a local file in `prompts/10-project.md` and state only what is new.
3. **Deviate.** Record an override in `prompts/20-deviations.md`, quoting the exact shared line it overrides:

   ```markdown
   ## DEVIATION: no published site

   - anchor: common.in/prompts/03-conventions.md
   - quote: <one complete line, verbatim from the anchor file>
   - reason: this project produces no site, so the page rules do not apply
   - review: 2027-01-01
   ```

   When a later bundle version rewrites that line, `rules-check` fails and forces a re-review.

## Declaring project structure and capabilities

A project declares extra root files or directories in `prompts/10-project.md` under `## Project Structure`, one backticked path per line (trailing slash for directories), and declares active capabilities under `## Capabilities In Use`.

## Versioning

`v<date>.<counter>`: `v2026-12-08.1`. `date` is the local `YYYY-MM-DD`, and `counter` starts at 1 each day. `VERSION` holds the version without the leading `v`, and `make next` prints the next free one.

This tag shape is deliberately unlike a project's `v<date>-<branch>` release tag (`common.in/prompts/capabilities/artifacts/04-release-and-publishing.md`), because this repository is branchless.

### House rules

- **Branchless.** Exactly one branch exists, and a release is made on it.
- **One release a day.** A second tag on the same date is refused unless `--same-day` is passed.
- **Stated impact.** Every `releases/v<version>.md` record declares `Impact: initial|breaking|additive|wording|internal`, and `internal` is checked against `MANIFEST`.

## License

MIT. See [LICENSE](LICENSE).
