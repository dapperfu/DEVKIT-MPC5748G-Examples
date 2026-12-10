#!/bin/sh
# Run cppcheck with the MISRA addon on the C files this build adds.
# Vendor files listed in common/c-deviations are excluded.

set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$root"

if command -v cppcheck >/dev/null 2>&1; then
    :
else
    printf 'cppcheck is not installed\n' >&2
    exit 1
fi

addon=""
for cand in \
    /usr/share/cppcheck/addons/misra.py \
    /usr/local/share/cppcheck/addons/misra.py
do
    if [ -f "$cand" ]; then
        addon="$cand"
    fi
done

files=""
for path in common/src/hw_init_stub.c; do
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
        files="${files} ${path}"
    fi
done

if [ -z "$files" ]; then
    exit 0
fi

if [ -n "$addon" ]; then
    # shellcheck disable=SC2086
    cppcheck --std=c89 --enable=warning,style --error-exitcode=1 \
        --addon="$addon" --suppress=missingIncludeSystem $files
else
    # shellcheck disable=SC2086
    cppcheck --std=c89 --enable=warning,style --error-exitcode=1 \
        --addon=misra --suppress=missingIncludeSystem $files
fi
