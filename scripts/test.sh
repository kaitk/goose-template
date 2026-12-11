#!/bin/sh
# Runs every test this repository has, and fails on the first step that fails:
# the typecheck of each root file under bench/, then the tests under
# test/<area>/ (test/run_tests.py, which reports all of its failures).
#
# GOOSE or GOOSE_COMMIT names the compiler (default: the pinned release,
# scripts/goose.sh), and CC the C compiler for goose build (default: the one
# goose build finds).
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
. "$root/scripts/goose.sh"
goose=$GOOSE

step() {
    echo
    echo "== $*"
}

for f in "$root"/bench/*.goose; do
    [ -f "$f" ] || continue
    step "check ${f#"$root"/}"
    "$goose" check "$f"
done

step "test/run_tests.py"
python3 "$root/test/run_tests.py"
