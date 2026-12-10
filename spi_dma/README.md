# spi_dma

## Overview

DEVKIT-MPC5748G board: SPI + DMA transfer example
*In Master DMA sends data to DSPI transfer register
*And Slave receives it and saves it into RAM using DMA

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| eDMA | Memory or peripheral DMA |
| SPI / DSPI | Master and slave transfer |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `spi_dma/spi_dma_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `spi_dma/spi_dma_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `spi_dma/spi_dma_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `spi.c: SIUL2.MSCR[PG2].B.SSS = 2;                /* Pad PG2: Source signal is DSPI_3 SOUT  */`
- `spi.c: SIUL2.MSCR[PG2].B.OBE = 1;                /* Pad PG2: OBE=1. */`
- `spi.c: SIUL2.MSCR[PG2].B.SRC = 3;                /* Pad PG2: Full strength slew rate */`
- `spi.c: SIUL2.MSCR[PG4].B.SSS = 2;				/* Pad PG4: Source signal is DSPI_3 CLK  */`
- `spi.c: SIUL2.MSCR[PG4].B.OBE = 1;            	/* Pad PG4: OBE=1. */`
- `spi.c: SIUL2.MSCR[PG4].B.SRC = 3;                /* Pad PG4: Full strength slew rate */`
- `spi.c: SIUL2.MSCR[PG5].B.IBE = 1;               	/* Pad PG5: Enable pad for input DSPI_3 SIN */`
- `spi.c: SIUL2.MSCR[PG3].B.SSS = 2;                /* Pad PG3: Source signal is DSPI_3 CS0  */`
- `spi.c: SIUL2.MSCR[PG3].B.OBE = 1;                /* Pad PG3: OBE=1. */`
- `spi.c: SIUL2.MSCR[PG3].B.SRC = 3;                /* Pad PG3: Full strength slew rate */`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C spi_dma
make -C spi_dma size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C spi_dma/spi_dma_Z4_1`.

- `build/spi_dma/coreN/flash/spi_dma.elf` and `build/spi_dma/coreN/ram/spi_dma.elf`
- `build/spi_dma/spi_dma_flash.hex`
- `build/spi_dma/spi_dma_flash.s19`
- `build/spi_dma/spi_dma_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C spi_dma flash
make -C spi_dma verify
```

`flash` programs `build/spi_dma/spi_dma_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- In Master DMA sends data to DSPI transfer register
- And Slave receives it and saves it into RAM using DMA
- edma.c - DMA example for SPI transfer
- Rev 1.0 09 Apr 2015 S Mihalik - Initial version
- Rev 2.0 22 Apr 2015 S OBrien  - For SPI example
- Description: TCD 16: Receives SPI data on SPI_0

## Implementation

- `spi_dma/spi_dma_Z4_1/src/edma.c`
- `spi_dma/spi_dma_Z4_1/src/spi.c`
- `spi_dma/spi_dma_Z4_1/src/spi_dma_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `spi_dma/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
