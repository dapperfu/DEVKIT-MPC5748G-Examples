# emios

## Overview

DEVKIT-MPC5748G board: eMIOS example
Shows how to configure and use eMIOS in MCB, OPWMB, OPWFMB, IPM, IPWM modes

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| SIUL2 | User LEDs and pad configuration |
| eMIOS | MCB, OPWMB, OPWFMB, IPM, IPWM |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `emios/emios_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `emios/emios_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `emios/emios_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `emios.c: SIUL2.MSCR[PF6].B.SSS = 1;      /* Pad PF6: Source signal is E0UC_23_X */`
- `emios.c: SIUL2.MSCR[PF6].B.OBE = 1;      /* Pad PF6: OBE=1. */`
- `emios.c: SIUL2.MSCR[PF6].B.SRC = 3;      /* Pad PF6: Full strength slew rate */`
- `emios.c: SIUL2.MSCR[PJ4].B.OBE = 1;     /* Pad PJ4: OBE=1 (DS9 LED on NXP EVB) */`
- `emios.c: SIUL2.MSCR[PJ4].B.SSS = 2;     /* Pad PJ4: Source signal is E1UC_18_Y  */`
- `emios.c: SIUL2.MSCR[PJ4].B.SRC = 3;     /* Pad PJ4: Full strength slew rate */`
- `emios.c: SIUL2.MSCR[PH3].B.IBE = 1;       	/* Pad PH3: Enable pad for input */`
- `emios.c: SIUL2.MSCR[PH4].B.IBE = 1;  		/* Pad PH4: Enable pad for input */`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C emios
make -C emios size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C emios/emios_Z4_1`.

- `build/emios/coreN/flash/emios.elf` and `build/emios/coreN/ram/emios.elf`
- `build/emios/emios_flash.hex`
- `build/emios/emios_flash.s19`
- `build/emios/emios_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C emios flash
make -C emios verify
```

`flash` programs `build/emios/emios_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Shows how to configure and use eMIOS in MCB, OPWMB, OPWFMB, IPM, IPWM modes
- DESCRIPTION: eMIOS modules functions
- 2.0	  S.M./S.O.     31 Mar 2014   Modified for adding input functions
- DESCRIPTION: Main C program for core 0 (e200z4a) to call eMIOS functions
- MCB: eMIOS1_CH23 is configured to count up to 1000, hence
- it demos a timer to generate trigger at 1000/1MHz = 1us

## Implementation

- `emios/emios_Z4_1/src/emios.c`
- `emios/emios_Z4_1/src/emios_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `emios/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
