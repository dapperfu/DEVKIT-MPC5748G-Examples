# reg_protection

## Overview

DEVKIT-MPC5748G board: Register Protection Example
*Demonstrates the LOCKing mechanism on registers
*Shows how register values can be protected from being modified

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| INTC | Hardware or software interrupt |
| FlexCAN 0 | CAN0 transmit or receive |
| Register protection | Lock registers against writes |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `reg_protection/reg_protection_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `reg_protection/reg_protection_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `reg_protection/reg_protection_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- This example does not write SIUL2.MSCR in its own sources. Pad setup, if any, is in the shared startup.

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C reg_protection
make -C reg_protection size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C reg_protection/reg_protection_Z4_1`.

- `build/reg_protection/coreN/flash/reg_protection.elf` and `build/reg_protection/coreN/ram/reg_protection.elf`
- `build/reg_protection/reg_protection_flash.hex`
- `build/reg_protection/reg_protection_flash.s19`
- `build/reg_protection/reg_protection_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C reg_protection flash
make -C reg_protection verify
```

`flash` programs `build/reg_protection/reg_protection_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Demonstrates the LOCKing mechanism on registers
- Shows how register values can be protected from being modified
- This is a generic base template for all core exceptions, excluding
- IVOR4 exceptions which have seperate handler
- This file starts in memory at the beginning of the
- ".core_exceptions_table_c2" section.

## Implementation

- `reg_protection/reg_protection_Z4_1/src/Vector.c`
- `reg_protection/reg_protection_Z4_1/src/intc_sw_handlers.S`
- `reg_protection/reg_protection_Z4_1/src/reg_protection_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `reg_protection/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
