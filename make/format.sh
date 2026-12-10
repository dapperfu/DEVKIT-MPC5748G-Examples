#!/bin/sh
# Check formatting of the C files this build adds.
# Vendor files listed in common/c-deviations are not formatted.

set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$root"

if command -v clang-format >/dev/null 2>&1; then
    :
else
    printf 'clang-format is not installed\n' >&2
    exit 1
fi

files="common/src/hw_init_stub.c"
for path in $files; do
    skip=0
    while IFS= read -r row; do
        case "$row" in
            ''|'#'*) continue ;;
        esac
        dev=${row%%	*}
        if [ "$dev" = "$path" ]; then
            skip=1
        fi
    done < common/c-deviations
    if [ "$skip" -eq 0 ]; then
        clang-format --dry-run --Werror "$path"
    fi
done
