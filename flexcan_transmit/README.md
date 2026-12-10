# flexcan_transmit

## Overview

DEVKIT-MPC5748G board: CAN0 Transmit Example
*Continuously transmits the message to CAN0 port
*Can be used with receive project on another board
*Or observe the waveforms on pins of port P5 on board

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| FlexCAN 0 | CAN0 transmit or receive |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `flexcan_transmit/flexcan_transmit_Z4_0` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `flexcan_transmit/flexcan_transmit_Z4_1` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `flexcan_transmit/flexcan_transmit_Z2` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `can.c: SIUL2.MSCR[16].B.SSS = 1;    	/* Pad PB0: Source signal is CAN0_TX  */`
- `can.c: SIUL2.MSCR[16].B.OBE = 1;    	/* Pad PB0: Output Buffer Enable */`
- `can.c: SIUL2.MSCR[16].B.SRC = 3;    	/* Pad PB0: Maximum slew rate */`
- `can.c: SIUL2.MSCR[17].B.IBE = 1;    	/* Pad PB1: Enable pad for input - CAN0_RX */`
- `can.c: SIUL2.MSCR[16].B.SSS = 1;    	/* Pad PB0: Source signal is CAN0_TX  */`
- `can.c: SIUL2.MSCR[16].B.OBE = 1;    	/* Pad PB0: Output Buffer Enable */`
- `can.c: SIUL2.MSCR[16].B.SRC = 3;    	/* Pad PB0: Maximum slew rate */`
- `can.c: SIUL2.MSCR[17].B.IBE = 1;    	/* Pad PB1: Enable pad for input - CAN0_RX */`
- `can.c: SIUL2.MSCR[PA10].B.OBE = 1;  /* Pad PA10 (10): OBE=1. On EVB enable low DS4 LED */`
- `main_Z4_0.c: SIUL2.MSCR[PA10].B.OBE = 1;  /* Pad PA10 (10): OBE=1. On EVB enable low DS4 LED */`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C flexcan_transmit
make -C flexcan_transmit size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C flexcan_transmit/flexcan_transmit_Z4_0`.

- `build/flexcan_transmit/coreN/flash/flexcan_transmit.elf` and `build/flexcan_transmit/coreN/ram/flexcan_transmit.elf`
- `build/flexcan_transmit/flexcan_transmit_flash.hex`
- `build/flexcan_transmit/flexcan_transmit_flash.s19`
- `build/flexcan_transmit/flexcan_transmit_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C flexcan_transmit flash
make -C flexcan_transmit verify
```

`flash` programs `build/flexcan_transmit/flexcan_transmit_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Continuously transmits the message to CAN0 port
- Can be used with receive project on another board
- Or observe the waveforms on pins of port P5 on board
- DESCRIPTION: CAN Driver Functions
- 1.1	 S Mihalik            09 Mar 2015   Change from MPC5748G: 96 buffers.
- DESCRIPTION: Main C program for core 0 (e200z4a) to call FlexCAN functions

## Implementation

- `flexcan_transmit/flexcan_transmit_Z4_0/src/can.c`
- `flexcan_transmit/flexcan_transmit_Z4_0/src/main_Z4_0.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `flexcan_transmit/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
