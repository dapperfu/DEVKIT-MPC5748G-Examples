# flash_rw

## Overview

DEVKIT-MPC5748G board: Flash read/write example
Demonstrates how to Unlock, erase and program flash mid-block 0x00FB_8000 - 0x00FB_FFFF

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| C55FMC | Erase and program a data block |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `flash_rw/flash_rw_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `flash_rw/flash_rw_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `flash_rw/flash_rw_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- This example does not write SIUL2.MSCR in its own sources. Pad setup, if any, is in the shared startup.

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C flash_rw
make -C flash_rw size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C flash_rw/flash_rw_Z4_1`.

- `build/flash_rw/coreN/flash/flash_rw.elf` and `build/flash_rw/coreN/ram/flash_rw.elf`
- `build/flash_rw/flash_rw_flash.hex`
- `build/flash_rw/flash_rw_flash.s19`
- `build/flash_rw/flash_rw_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C flash_rw flash
make -C flash_rw verify
```

`flash` programs `build/flash_rw/flash_rw_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Demonstrates how to Unlock, erase and program flash mid-block 0x00FB_8000 - 0x00FB_FFFF
- PLATFORM:	 DEVKIT-MPC5748G
- DESCRIPTION:  Examples demonstrates how to Unlock, erase and program
- flash mid-block 0x00FB_8000 - 0x00FB_FFFF.
- Mid-block: 0x00FB_8000 - 0x00FB_FFFF, 32K, partition 3
- It first writes the value at the mid-block locations and

## Implementation

- `flash_rw/flash_rw_Z4_1/src/flash_rw_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `flash_rw/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
