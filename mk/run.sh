#!/bin/sh
# Flash every merged image when MPC5748G_FLASH_CMD is set.
# Otherwise print the S-record and HEX paths.

set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
map="${root}/mk/cores.txt"

seen=$(mktemp "${root}/build/run.XXXXXX")
trap 'rm -f "$seen"' EXIT
mkdir -p "${root}/build"

while IFS= read -r row; do
    case "$row" in
        ''|'#'*) continue ;;
    esac
    ex=""
    for tok in $row; do
        key=${tok%%=*}
        val=${tok#*=}
        if [ "$key" = "example" ]; then
            ex=$val
        fi
    done
    if [ -z "$ex" ]; then
        continue
    fi
    if grep -q "^${ex}$" "$seen"; then
        continue
    fi
    printf '%s\n' "$ex" >> "$seen"
    s19="${root}/build/${ex}/${ex}_flash.s19"
    hex="${root}/build/${ex}/${ex}_flash.hex"
    if [ ! -f "$s19" ] || [ ! -f "$hex" ]; then
        printf 'missing merged flash image for %s\n' "$ex" >&2
        exit 1
    fi
    if [ -n "${MPC5748G_FLASH_CMD:-}" ]; then
        # shellcheck disable=SC2086
        ${MPC5748G_FLASH_CMD} "$s19"
    else
        printf '%s\n%s\n' "$s19" "$hex"
    fi
done < "$map"
