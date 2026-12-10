# edma

## Overview

DEVKIT-MPC5748G board: Simple DMA Transfer
*Moves string from one RAM location to the other
*Compliments Writing to port pin

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| eDMA | Memory or peripheral DMA |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `edma/edma_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `edma/edma_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `edma/edma_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `edma_Z4_1.c: SIUL2.MSCR[PA10].B.OBE = 1;  /* Pad PA10 (10): Enable output to pad */`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C edma
make -C edma size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C edma/edma_Z4_1`.

- `build/edma/coreN/flash/edma.elf` and `build/edma/coreN/ram/edma.elf`
- `build/edma/edma_flash.hex`
- `build/edma/edma_flash.s19`
- `build/edma/edma_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C edma flash
make -C edma verify
```

`flash` programs `build/edma/edma_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Moves string from one RAM location to the other
- Compliments Writing to port pin
- edma.c - DMA example TCD initialization
- Rev 1.0 09 Apr 2015 S Mihalik - Initial version
- Description: TCD 0: Transfers string from RAM to RAM
- TCD 1: Transfers alternate 0's/1's to I/O port pin

## Implementation

- `edma/edma_Z4_1/src/edma.c`
- `edma/edma_Z4_1/src/edma_Z4_1.c`
- `edma/edma_Z4_1/src/mode.c`
- `edma/edma_Z4_1/src/smpu.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `edma/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
