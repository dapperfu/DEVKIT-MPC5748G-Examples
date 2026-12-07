#!/bin/sh
# Compile one C or assembly file for a core layout.
# Usage: compile-one.sh OUTPUT SOURCE EXAMPLE CORE
# CC may override the compiler.

set -eu

if [ "$#" -ne 4 ]; then
    printf 'usage: compile-one.sh OUTPUT SOURCE EXAMPLE CORE\n' >&2
    exit 1
fi

out="$1"
src="$2"
example="$3"
core="$4"

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
describe="${root}/mk/describe.sh"

case "$out" in
    */flash/*) layout=flash ;;
    */ram/*) layout=ram ;;
    *)
        printf 'output path has no flash or ram layout: %s\n' "$out" >&2
        exit 1
        ;;
esac

if [ -n "${CC:-}" ]; then
    cc="$CC"
else
    cc="/opt/e200-toolchain/bin/powerpc-unknown-eabi-clang"
fi

arch=$("$describe" "$example" "$core" "$layout" arch)
includes=$("$describe" "$example" "$core" "$layout" includes)

case "$src" in
    *.S)
        flags=$("$describe" "$example" "$core" "$layout" asmflags)
        extra=""
        ;;
    *.c)
        flags=$("$describe" "$example" "$core" "$layout" cflags)
        rel=${src#"$root/"}
        extra=$(awk -F '\t' -v s="$rel" '$1 == s { print $2; exit }' "${root}/common/c-deviations")
        ;;
    *)
        printf 'unsupported source %s\n' "$src" >&2
        exit 1
        ;;
esac

mkdir -p "$(dirname "$out")"
# shellcheck disable=SC2086
"$cc" $arch $flags $extra $includes -I"$(dirname "$src")" -c "$src" -o "$out"
