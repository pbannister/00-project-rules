#!/bin/sh
#
# Prose prompts are shared and registered.
#
# Four files under prompts/prose/ make the prose pipeline: a README and three
# stage prompts. A shared file that no project can find is inert, so this checks
# the places that make the pipeline discoverable without loading it for an
# ordinary task: MANIFEST, the contract registry and its applicability note, the
# workflow load rule, the prompts index, and the defaults the supervision prompt
# uses to dispatch the stage agents.
set -eu

DIRECTORY_SCRIPT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
RULES_ROOT=$(CDPATH= cd -- "$DIRECTORY_SCRIPT/../.." && pwd)

fail() {
    echo "09-prose-prompts: $1" >&2
    exit 1
}

FILES="
prompts/prose/README.md
prompts/prose/01-prose-scoring.md
prompts/prose/02-prose-improvement.md
prompts/prose/03-prose-supervision.md
"

for rel in $FILES; do
    [ -f "$RULES_ROOT/$rel" ] || fail "missing shared file: $rel"
    grep -qxF -- "$rel" "$RULES_ROOT/MANIFEST" \
        || fail "not in MANIFEST: $rel"
done

grep -qF 'prompts/prose/*.md' "$RULES_ROOT/prompts/01-contract.md" \
    || fail 'contract section 2 has no prompts/prose/*.md row'
grep -qF 'A stage agent loads only its file' "$RULES_ROOT/prompts/01-contract.md" \
    || fail 'contract section 2 does not explain the stage-only load'
grep -qF 'prompts/prose/*.md' "$RULES_ROOT/prompts/02-workflow.md" \
    || fail 'workflow section 1 has no prose load rule'
grep -qF 'prose/' "$RULES_ROOT/prompts/README.md" \
    || fail 'prompts README does not index prose/'

for name in 01-prose-scoring.md 02-prose-improvement.md 03-prose-supervision.md; do
    grep -qF "prose/$name" "$RULES_ROOT/prompts/README.md" \
        || fail "prompts README does not list prose/$name"
    grep -qF 'This file is your only instruction set.' "$RULES_ROOT/prompts/prose/$name" \
        || fail "prose/$name does not declare itself the only instruction set"
done

grep -qF 'SCORING_PROMPT` - default: `prompts/prose/01-prose-scoring.md`' "$RULES_ROOT/prompts/prose/03-prose-supervision.md" \
    || fail 'supervision prompt does not default SCORING_PROMPT to prompts/prose/01-prose-scoring.md'
grep -qF 'IMPROVE_PROMPT` - default: `prompts/prose/02-prose-improvement.md`' "$RULES_ROOT/prompts/prose/03-prose-supervision.md" \
    || fail 'supervision prompt does not default IMPROVE_PROMPT to prompts/prose/02-prose-improvement.md'
grep -qF 'documents/10-readability-audit.md' "$RULES_ROOT/prompts/prose/03-prose-supervision.md" \
    || fail 'supervision prompt does not default REPORT to documents/10-readability-audit.md'

if grep -qF 'not in the contract section 2 registry' "$RULES_ROOT/prompts/prose/README.md"; then
    fail 'prose README still says the prompts are outside the contract registry'
fi

echo '09-prose-prompts: ok'
exit 0
