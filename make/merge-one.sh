#!/bin/sh
# Merge one example's core ELFs into Motorola S-record and Intel HEX.
# Usage: merge-one.sh EXAMPLE LAYOUT
# LAYOUT is flash or ram. A tri-core example needs all three ELFs.
# SingleElf converts its one combined ELF.

set -eu

if [ "$#" -ne 2 ]; then
    printf 'usage: merge-one.sh EXAMPLE LAYOUT\n' >&2
    exit 1
fi

example="$1"
layout="$2"
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
map="${root}/make/cores.txt"
objcopy="powerpc-unknown-eabi-llvm-objcopy"
if ! command -v "$objcopy" >/dev/null 2>&1; then
    printf 'Missing LLVM e200 EABI tool: %s\n' "$objcopy" >&2
    printf 'Put the LLVM e200 EABI toolchain bin directory on PATH.\n' >&2
    exit 1
fi

kind=""
cores=""
while IFS= read -r row; do
    case "$row" in
        ''|'#'*) continue ;;
    esac
    ex=""
    co=""
    kd=""
    for tok in $row; do
        key=${tok%%=*}
        val=${tok#*=}
        case "$key" in
            example) ex=$val ;;
            core) co=$val ;;
            kind) kd=$val ;;
        esac
    done
    if [ "$ex" = "$example" ]; then
        kind=$kd
        cores="${cores} ${co}"
    fi
done < "$map"

if [ -z "$kind" ]; then
    printf 'no core map entry for %s\n' "$example" >&2
    exit 1
fi

out="${root}/build/${example}"
mkdir -p "$out"
work=$(mktemp -d "${out}/srec.XXXXXX")
trap 'rm -rf "$work"' EXIT

inputs=""
for core in $cores; do
    if [ "$kind" = "singleelf" ]; then
        elf="${out}/combined/${layout}/${example}.elf"
    else
        elf="${out}/core${core}/${layout}/${example}.elf"
    fi
    if [ ! -f "$elf" ]; then
        printf 'missing %s\n' "$elf" >&2
        exit 1
    fi
    srec="${work}/core${core}.srec"
    "$objcopy" -O srec "$elf" "$srec"
    inputs="${inputs} ${srec}"
done

s19="${out}/${example}_${layout}.s19"
hex="${out}/${example}_${layout}.hex"
bin="${out}/${example}_${layout}.bin"
# shellcheck disable=SC2086
srec_cat $inputs -o "$s19" -motorola
# shellcheck disable=SC2086
srec_cat $inputs -o "$hex" -intel
# shellcheck disable=SC2086
srec_cat $inputs -o "$bin" -binary
printf '%s\n%s\n%s\n' "$s19" "$hex" "$bin"
