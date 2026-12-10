#!/bin/sh
# Exit nonzero when a system LLVM e200 EABI tool is not on PATH.
set -eu
missing=""
for t in "$@"; do
    if ! command -v "$t" >/dev/null 2>&1; then
        missing="$missing $t"
    fi
done
if [ -n "$missing" ]; then
    printf 'Missing LLVM e200 EABI tool(s):%s\n' "$missing" >&2
    printf 'Put the LLVM e200 EABI toolchain bin directory on PATH.\n' >&2
    exit 1
fi
