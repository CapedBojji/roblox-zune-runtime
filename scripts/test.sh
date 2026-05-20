#!/usr/bin/env bash
# Run all phase test files via `zune test`.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
shopt -s globstar nullglob
for f in tests/**/*_test.luau; do
    echo "--- $f"
    if ! mise x -- zune test "$f"; then
        fail=1
    fi
done
for f in examples/*.luau; do
    echo "--- $f"
    if ! mise x -- zune run "$f"; then
        fail=1
    fi
done
exit "$fail"
