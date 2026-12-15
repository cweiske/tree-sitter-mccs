#!/bin/sh
# Parse all example files, with LF and CRLF line endings.
# They must parse without errors.
set -u
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

for f in examples/*.mccs; do
    sed 's/$/\r/' "$f" > "$tmp/$(basename "$f")"
done

fail=0
for f in examples/*.mccs "$tmp"/*; do
    if ! tree-sitter parse -q "$f" > /dev/null 2>&1; then
        echo "FAIL (unexpected error): $f"
        fail=1
    fi
done

[ $fail -eq 0 ] && echo "all examples parse cleanly"
exit $fail
