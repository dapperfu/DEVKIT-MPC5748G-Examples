# sema4

## Overview

DEVKIT-MPC5748G board: Semaphore Example
*Shows how raising semaphore locks the other cores
 when required by the application

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| SIUL2 | User LEDs and pad configuration |
| SEMA42 | Cross-core lock |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `sema4/sema4_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `sema4/sema4_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `sema4/sema4_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `gpio.c: SIUL2.MSCR[PA10].B.SSS = 0;			/* Pin functionality as GPIO */`
- `gpio.c: SIUL2.MSCR[PA10].B.OBE = 1;         /* Output Buffer Enable on */`
- `gpio.c: SIUL2.MSCR[PA10].B.IBE = 0;			/* Input Buffer Enable off */`
- `gpio.c: SIUL2.MSCR[PA7].B.SSS = 0;			/* Pin functionality as GPIO */`
- `gpio.c: SIUL2.MSCR[PA7].B.OBE = 1;          /* Output Buffer Enable on */`
- `gpio.c: SIUL2.MSCR[PA7].B.IBE = 0;			/* Input Buffer Enable off */`
- `gpio.c: SIUL2.MSCR[PH13].B.SSS = 0;			/* Pin functionality as GPIO */`
- `gpio.c: SIUL2.MSCR[PH13].B.OBE = 1;         /* Output Buffer Enable on */`
- `gpio.c: SIUL2.MSCR[PH13].B.IBE = 0;			/* Input Buffer Enable off */`
- `gpio.c: SIUL2.MSCR[PC4].B.SSS = 0;			/* Pin functionality as GPIO */`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C sema4
make -C sema4 size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C sema4/sema4_Z4_1`.

- `build/sema4/coreN/flash/sema4.elf` and `build/sema4/coreN/ram/sema4.elf`
- `build/sema4/sema4_flash.hex`
- `build/sema4/sema4_flash.s19`
- `build/sema4/sema4_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C sema4 flash
make -C sema4 verify
```

`flash` programs `build/sema4/sema4_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Shows how raising semaphore locks the other cores
- when required by the application
- Created on: Feb 23, 2016
- DESCRIPTION: Main C program for e200z4a to demonstrate semaphores.
- When EVB button SW2 is pushed, core attempts to acquire
- If successful, turns on DS4 LED until button is released.When

## Implementation

- `sema4/sema4_Z4_1/src/gpio.c`
- `sema4/sema4_Z4_1/src/sema4_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `sema4/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
