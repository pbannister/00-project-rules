#!/bin/sh
#
# test_helpers.sh: shared definitions for the tests in tests/.
#
# This file is sourced, not executed: scripts/tests-run.sh executes only
# tests/*.sh, so a helper under tests/lib/ never runs on its own. A test uses
# it with:
#
#     . "$(dirname -- "$0")/lib/test_helpers.sh"
#
# The standard tool-gated skip message is "SKIP: missing tool: <tool>", so a
# skip is visible in the run transcript without being a failure.

# skip_test MESSAGE: report a clean skip and exit 0.
skip_test() {
    echo "SKIP: $1"
    exit 0
}

# skip_unless_tool TOOL: skip cleanly when TOOL is not on PATH.
skip_unless_tool() {
    command -v "$1" >/dev/null 2>&1 || skip_test "missing tool: $1"
}

# fail_test TEST_NAME MESSAGE: report a failure and exit 1.
fail_test() {
    echo "$1: $2" >&2
    exit 1
}

# pass_test TEST_NAME: report success and exit 0.
pass_test() {
    echo "$1: ok"
    exit 0
}

# A project may extend these helpers. `tests/lib/project_helpers.sh` is
# project-owned, so a project adds its own helpers there instead of forking
# this file. Resolve it whether the calling test lives in `tests/` or in
# `common.in/tests/`, and guard against double-sourcing.
#
# PROJECT_ROOT is exported before the project file is sourced, so an extension
# reads the repository root from it instead of re-deriving the root from $0:
# $0 is the calling test's path, and it sits one level down for a test under
# tests/ but two for a shared test under common.in/tests/. An extension that
# re-derives from $0 alone breaks the moment a shared test sources it.
if [ "${_PROJECT_HELPERS_LOADED:-0}" != 1 ]; then
    _directory_caller=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
    if [ "$(basename -- "$(dirname -- "$_directory_caller")")" = 'common.in' ]; then
        PROJECT_ROOT=$(CDPATH= cd -- "$_directory_caller/../.." && pwd)
    else
        PROJECT_ROOT=$(CDPATH= cd -- "$_directory_caller/.." && pwd)
    fi
    export PROJECT_ROOT
    if [ -f "$_directory_caller/lib/project_helpers.sh" ]; then
        _PROJECT_HELPERS_LOADED=1
        . "$_directory_caller/lib/project_helpers.sh"
    elif [ "$(basename -- "$(dirname -- "$_directory_caller")")" = 'common.in' ] \
            && [ -f "$_directory_caller/../../tests/lib/project_helpers.sh" ]; then
        _PROJECT_HELPERS_LOADED=1
        . "$_directory_caller/../../tests/lib/project_helpers.sh"
    fi
    unset _directory_caller
fi
