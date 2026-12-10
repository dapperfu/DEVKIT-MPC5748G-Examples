#!/bin/sh
# Write the per-core and per-example Makefiles from make/cores.txt.
# GNU Make is the public build interface. This script does not write CMake.

set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
map="${root}/make/cores.txt"

examples=$(mktemp)
trap 'rm -f "$examples"' EXIT
: > "$examples"

while IFS= read -r row; do
    case "$row" in
        ''|'#'*) continue ;;
    esac
    example=""
    core=""
    dir=""
    kind=""
    for tok in $row; do
        key=${tok%%=*}
        val=${tok#*=}
        case "$key" in
            example) example=$val ;;
            core) core=$val ;;
            dir) dir=$val ;;
            kind) kind=$val ;;
        esac
    done
    if [ -z "$example" ] || [ -z "$dir" ]; then
        printf 'bad map line: %s\n' "$row" >&2
        exit 1
    fi
    if ! grep -qx "$example" "$examples"; then
        printf '%s %s\n' "$example" "$kind" >> "$examples"
    fi

    depth=$(printf '%s\n' "$dir" | awk -F/ '{ print NF }')
    prefix=""
    n=0
    while [ "$n" -lt "$depth" ]; do
        if [ -z "$prefix" ]; then
            prefix=".."
        else
            prefix="${prefix}/.."
        fi
        n=$((n + 1))
    done

    cat > "${root}/${dir}/Makefile" << EOF
# Core image for ${example}. Shared rules live in make/.
EXAMPLE := ${example}
CORE := ${core}
REPO_ROOT := \$(abspath \$(dir \$(lastword \$(MAKEFILE_LIST)))/${prefix})
include \$(REPO_ROOT)/make/include.mk
EOF
done < "$map"

while read -r example kind; do
    if [ "$kind" = "singleelf" ]; then
        continue
    fi
    cat > "${root}/${example}/Makefile" << EOF
# ${example}: build every core and merge one flash image.
EXAMPLE := ${example}
REPO_ROOT := \$(abspath \$(dir \$(lastword \$(MAKEFILE_LIST)))/..)
include \$(REPO_ROOT)/make/example.mk
EOF
done < "$examples"
