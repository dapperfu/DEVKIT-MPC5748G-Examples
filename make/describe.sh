#!/bin/sh
# Print one field of a core build description.
# Usage: describe.sh EXAMPLE CORE LAYOUT FIELD
# LAYOUT is flash or ram.
# FIELD is arch, cflags, asmflags, includes, lddefs, or sources.
# sources are absolute paths, one per line. Other fields are one line.

set -eu

if [ "$#" -ne 4 ]; then
    printf 'usage: describe.sh EXAMPLE CORE LAYOUT FIELD\n' >&2
    exit 1
fi

EXAMPLE="$1"
CORE="$2"
LAYOUT="$3"
FIELD="$4"

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
MAP="${ROOT}/make/cores.txt"

line=""
while IFS= read -r row; do
    case "$row" in
        ''|'#'*) continue ;;
    esac
    ex=""
    co=""
    for tok in $row; do
        key=${tok%%=*}
        val=${tok#*=}
        if [ "$key" = "example" ]; then
            ex=$val
        fi
        if [ "$key" = "core" ]; then
            co=$val
        fi
    done
    if [ "$ex" = "$EXAMPLE" ] && [ "$co" = "$CORE" ]; then
        line=$row
        break
    fi
done < "$MAP"

if [ -z "$line" ]; then
    printf 'no core map entry for %s core %s\n' "$EXAMPLE" "$CORE" >&2
    exit 1
fi

dir=""
family=""
cpu=""
float=""
flash=""
sram=""
mode=""
kind=""
for tok in $line; do
    key=${tok%%=*}
    val=${tok#*=}
    case "$key" in
        dir) dir=$val ;;
        family) family=$val ;;
        cpu) cpu=$val ;;
        float) float=$val ;;
        flash) flash=$val ;;
        sram) sram=$val ;;
        mode) mode=$val ;;
        kind) kind=$val ;;
    esac
done

case "$family" in
    a) famdir=family_a ;;
    *) famdir=$family ;;
esac

case "$float" in
    hard) float_flags="-mhard-float" ;;
    soft) float_flags="-msoft-float -Wno-missing-multilib" ;;
    *)
        printf 'unknown float %s\n' "$float" >&2
        exit 1
        ;;
esac

case "$kind" in
    singleelf) single=1; outname=combined ;;
    *) single=0; outname="core${CORE}" ;;
esac

defs="-DMPC574xG -DTURN_ON_CPU0 -DTURN_ON_CPU1 -DTURN_ON_CPU2 -DDEBUG_SECONDARY_CORES"
case "$EXAMPLE" in
    freertos|freertos_*|devkit_can|devkit_tcp)
        defs="${defs} -DCORE_INDEX=${CORE}"
        case "$EXAMPLE" in
            freertos_roundrobin) defs="${defs} -DAPP_ID=2" ;;
            freertos_pcp) defs="${defs} -DAPP_ID=3" ;;
            freertos_benchmark) defs="${defs} -DAPP_ID=4" ;;
            *) defs="${defs} -DAPP_ID=0" ;;
        esac
        ;;
esac
if [ "$LAYOUT" = "flash" ]; then
    defs="${defs} -DSTART_FROM_FLASH"
    lddefs="-DLAYOUT_FLASH=1 -DFLASH_ORG=${flash} -DSRAM_BASE=${sram} -DSINGLEELF=${single}"
elif [ "$LAYOUT" = "ram" ]; then
    lddefs="-DLAYOUT_RAM=1 -DSRAM_BASE=${sram} -DSINGLEELF=${single}"
else
    printf 'layout must be flash or ram\n' >&2
    exit 1
fi

arch="-mcpu=${cpu} -mvle ${float_flags}"
cflags="-std=c89 -Wall -Wextra -Werror -ffreestanding -fno-builtin -g -O0 -ffunction-sections -fdata-sections -fsigned-char --no-default-config ${defs}"
# Per-core images always call hw_init; core 1 and core 2 link the stub.
# SingleElf defines HW_INIT only in the boot wrapper.
asm_hw=""
if [ "$kind" = "core" ]; then
    asm_hw="-DHW_INIT"
fi
asmflags="-x assembler-with-cpp -Wall -g -O0 -ffunction-sections -fdata-sections --no-default-config ${asm_hw} ${defs} -include ${ROOT}/make/powerpc-regnames.h"

includes="-I${ROOT}/${dir}/include"
if [ -d "${ROOT}/common/include/${famdir}" ]; then
    includes="${includes} -I${ROOT}/common/include/${famdir}"
fi
includes="${includes} -I${ROOT}/common/include"
case "$EXAMPLE" in
    freertos|freertos_*|devkit_can|devkit_tcp)
        cflags="-std=gnu11 -Wall -Wextra -Wno-unused-parameter -Wno-unused-function -ffreestanding -fno-builtin -g -O0 -ffunction-sections -fdata-sections -fsigned-char --no-default-config -isystem /opt/e200-toolchain/lib/llvm/lib/clang/24/include ${defs}"
        includes="${includes} -I${ROOT}/common/freertos/libc -I${ROOT}/common/freertos -I${ROOT}/third_party/FreeRTOS-Kernel/include"
        ;;
esac

mkdir -p "${ROOT}/build"
list=$(mktemp "${ROOT}/build/describe.XXXXXX")
trap 'rm -f "$list"' EXIT

if [ -d "${ROOT}/${dir}/src" ]; then
    find "${ROOT}/${dir}/src" -type f \( -name '*.c' -o -name '*.S' \) >> "$list"
fi
case "$EXAMPLE" in
    freertos|freertos_*|devkit_can|devkit_tcp)
        find "${ROOT}/common/freertos" -type f \( -name '*.c' -o -name '*.S' \) >> "$list"
        find "${ROOT}/third_party/FreeRTOS-Kernel" -maxdepth 1 -type f -name '*.c' >> "$list"
        printf '%s\n' "${ROOT}/third_party/FreeRTOS-Kernel/portable/MemMang/heap_4.c" >> "$list"
        ;;
esac
if [ -d "${ROOT}/${dir}/Project_Settings/Startup_Code" ]; then
    find "${ROOT}/${dir}/Project_Settings/Startup_Code" -type f -name '*.S' >> "$list"
fi

if grep -q 'Core[012]startup\.S$' "$list"; then
    grep -v '/startup\.S$' "$list" > "${list}.keep" || true
    mv "${list}.keep" "$list"
fi

seen() {
    name="$1"
    while IFS= read -r existing; do
        base=${existing##*/}
        if [ "$base" = "$name" ]; then
            return 0
        fi
    done < "$list"
    return 1
}

try_add() {
    name="$1"
    shift
    if seen "$name"; then
        return 0
    fi
    for cand in "$@"; do
        if [ -f "$cand" ]; then
            printf '%s\n' "$cand" >> "$list"
            return 0
        fi
    done
    return 0
}

coredir="${ROOT}/common/core${CORE}"
if seen Core0startup.S; then
    :
else
    try_add startup.S \
        "${ROOT}/${dir}/Project_Settings/Startup_Code/startup.S" \
        "${ROOT}/common/startup/${famdir}/startup.S"
fi
try_add intc_sw_handlers.S \
    "${ROOT}/${dir}/src/intc_sw_handlers.S" \
    "${coredir}/${famdir}/intc_sw_handlers.S" \
    "${coredir}/shared/intc_sw_handlers.S"
if seen Vector0.c; then
    :
else
    try_add Vector.c \
        "${ROOT}/${dir}/src/Vector.c" \
        "${ROOT}/common/src/${famdir}/Vector.c" \
        "${ROOT}/common/src/Vector.c"
fi
try_add MPC57xx__Interrupt_Init.c \
    "${ROOT}/${dir}/src/MPC57xx__Interrupt_Init.c" \
    "${ROOT}/common/src/${famdir}/MPC57xx__Interrupt_Init.c" \
    "${ROOT}/common/src/MPC57xx__Interrupt_Init.c"
try_add intc_SW_mode_isr_vectors_MPC5748G.c \
    "${ROOT}/${dir}/src/intc_SW_mode_isr_vectors_MPC5748G.c" \
    "${ROOT}/common/src/${famdir}/intc_SW_mode_isr_vectors_MPC5748G.c" \
    "${ROOT}/common/src/intc_SW_mode_isr_vectors_MPC5748G.c"

if [ "$CORE" = "0" ] || [ "$kind" = "singleelf" ]; then
    try_add flashrchw.c \
        "${ROOT}/${dir}/src/flashrchw.c" \
        "${ROOT}/common/src/${famdir}/flashrchw.c" \
        "${ROOT}/common/src/flashrchw.c"
fi

if [ "$mode" = "1" ] && [ "$CORE" = "0" ]; then
    try_add mode.c \
        "${ROOT}/${dir}/src/mode.c" \
        "${ROOT}/common/src/${famdir}/mode.c" \
        "${ROOT}/common/src/mode.c"
fi

if [ "$kind" = "core" ] && [ "$CORE" != "0" ]; then
    try_add hw_init_stub.c "${ROOT}/common/src/hw_init_stub.c"
fi

sort -u "$list" -o "$list"

case "$FIELD" in
    arch) printf '%s\n' "$arch" ;;
    cflags) printf '%s\n' "$cflags" ;;
    asmflags) printf '%s\n' "$asmflags" ;;
    includes) printf '%s\n' "$includes" ;;
    lddefs) printf '%s\n' "$lddefs" ;;
    sources) cat "$list" ;;
    outdir) printf '%s\n' "${ROOT}/build/${EXAMPLE}/${outname}/${LAYOUT}" ;;
    *)
        printf 'unknown field %s\n' "$FIELD" >&2
        exit 1
        ;;
esac
