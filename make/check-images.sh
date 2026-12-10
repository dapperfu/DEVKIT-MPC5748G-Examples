#!/bin/sh
# Confirm each merged flash image contains the boot header and every core.
# SingleElf is one image, so it is checked for the header and core 0 only.

set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
map="${root}/make/cores.txt"
fail=0

examples=$(mktemp "${root}/build/examples.XXXXXX")
kinds=$(mktemp "${root}/build/kinds.XXXXXX")
trap 'rm -f "$examples" "$kinds"' EXIT
mkdir -p "${root}/build"

while IFS= read -r row; do
    case "$row" in
        ''|'#'*) continue ;;
    esac
    ex=""
    kd=""
    for tok in $row; do
        key=${tok%%=*}
        val=${tok#*=}
        case "$key" in
            example) ex=$val ;;
            kind) kd=$val ;;
        esac
    done
    if [ -n "$ex" ]; then
        printf '%s %s\n' "$ex" "$kd" >> "$kinds"
    fi
done < "$map"

awk '{ if (!seen[$1]++) print $1, $2 }' "$kinds" > "$examples"

only="${1:-}"
if [ -n "$only" ]; then
    grep -E "^${only} " "$examples" > "${examples}.one" || {
        printf 'no example %s in the core map\n' "$only" >&2
        exit 1
    }
    mv "${examples}.one" "$examples"
fi

while read -r example kind; do
    s19="${root}/build/${example}/${example}_flash.s19"
    if [ ! -f "$s19" ]; then
        printf 'missing %s\n' "$s19" >&2
        fail=1
        continue
    fi
    info=$(srec_info "$s19")
    addrs="00FA0000 01000000"
    if [ "$kind" != "singleelf" ]; then
        addrs="${addrs} 011D0000 013A0000"
    fi
    bad=0
    for addr in $addrs; do
        if printf '%s\n' "$info" | grep -i -q "$addr"; then
            :
        else
            printf '%s does not contain %s\n' "$s19" "$addr" >&2
            bad=1
            fail=1
        fi
    done
    if [ "$bad" -eq 0 ]; then
        printf 'ok %s\n' "$example"
    fi
done < "$examples"

exit "$fail"
