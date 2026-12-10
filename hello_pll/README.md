# hello_pll

## Overview

DEVKIT-MPC5748G board: Simple example to configure clocks
*Includes functionality of "hello" project
*Configures the system clock to 160 MHz
*Configures different clock groups

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| SIUL2 | User LEDs and pad configuration |
| PLL / MC_CGM | System clock 160 MHz |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `hello_pll/hello_pll_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `hello_pll/hello_pll_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `hello_pll/hello_pll_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `clk.c: SIUL2.MSCR[PG7].R = 0x02000003;       /* SRC=2 (Full drive w/o slew) SSS=3 (CLKOUT_0)*/`
- `clk.c: SIUL2.MSCR[PG7].R = 0x02000003;        /* PG7 = 103 */`
- `hello+pll_Z4_1.c: SIUL2.MSCR[PA10].B.OBE = 1; /* Pad PA10 (10): OBE=1. On EVB active low DS4 LED */`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C hello_pll
make -C hello_pll size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C hello_pll/hello_pll_Z4_1`.

- `build/hello_pll/coreN/flash/hello_pll.elf` and `build/hello_pll/coreN/ram/hello_pll.elf`
- `build/hello_pll/hello_pll_flash.hex`
- `build/hello_pll/hello_pll_flash.s19`
- `build/hello_pll/hello_pll_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C hello_pll flash
make -C hello_pll verify
```

`flash` programs `build/hello_pll/hello_pll_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Includes functionality of "hello" project
- Configures the system clock to 160 MHz
- Configures different clock groups
- DESCRIPTION: Clock out functions
- DESCRIPTION: Main C program for core 0 (e200z4a)
- Configures the system clock to 160 MHz and also configures

## Implementation

- `hello_pll/hello_pll_Z4_1/src/clk.c`
- `hello_pll/hello_pll_Z4_1/src/hello+pll_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `hello_pll/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
