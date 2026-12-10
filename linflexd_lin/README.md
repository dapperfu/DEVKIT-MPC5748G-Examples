# linflexd_lin

## Overview

DEVKIT-MPC5748G board: LINFlexD Example
*Continuously transfers data on LIN0 port
*Using oscilloscope one can observe transmitted waveforms

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| FlexCAN 0 | CAN0 transmit or receive |
| LINFlexD | LIN or UART |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `linflexd_lin/linflexd_lin_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `linflexd_lin/linflexd_lin_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `linflexd_lin/linflexd_lin_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `linflexd_lin.c: SIUL2.MSCR[PB2].B.SSS = 1;      	/* Pad PB2: Source signal is LIN0_TX  */`
- `linflexd_lin.c: SIUL2.MSCR[PB2].B.OBE = 1;      	/* Pad PB2: OBE=1. */`
- `linflexd_lin.c: SIUL2.MSCR[PB2].B.SRC = 3;      	/* Pad PB2: Full strength slew rate */`
- `linflexd_lin.c: SIUL2.MSCR[PB3].B.IBE = 1;      	/* Pad PB3: Enable pad for input */`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C linflexd_lin
make -C linflexd_lin size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C linflexd_lin/linflexd_lin_Z4_1`.

- `build/linflexd_lin/coreN/flash/linflexd_lin.elf` and `build/linflexd_lin/coreN/ram/linflexd_lin.elf`
- `build/linflexd_lin/linflexd_lin_flash.hex`
- `build/linflexd_lin/linflexd_lin_flash.s19`
- `build/linflexd_lin/linflexd_lin_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C linflexd_lin flash
make -C linflexd_lin verify
```

`flash` programs `build/linflexd_lin/linflexd_lin_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Continuously transfers data on LIN0 port
- Using oscilloscope one can observe transmitted waveforms
- DESCRIPTION: Transmit & receive LIN messages using LINflexD modules.
- - LINFlexD_0 module divides its 80 MHz LIN_CLK input to get 10.417K baud.
- - Transmit function sends 'hello   ' as 8 bytes with ID 0x35.
- - Receive function requests data from slave with ID 0x35. An external

## Implementation

- `linflexd_lin/linflexd_lin_Z4_1/src/linflexd_lin.c`
- `linflexd_lin/linflexd_lin_Z4_1/src/linflexd_lin_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `linflexd_lin/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
