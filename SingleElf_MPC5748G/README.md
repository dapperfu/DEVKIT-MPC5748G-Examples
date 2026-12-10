# SingleElf_MPC5748G

## Overview

This project combines initialization and support for all cores built into a single ELF executable.

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| INTC | Hardware or software interrupt |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| all | `SingleElf_MPC5748G` | e200z4 | hard-float | `0x01000000` | `0x40000000` |

- This example does not write SIUL2.MSCR in its own sources. Pad setup, if any, is in the shared startup.

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C SingleElf_MPC5748G
make -C SingleElf_MPC5748G size
```

One ELF holds all three cores. Flash entry is `0x01000000`. A RAM link is also built.

- `build/SingleElf_MPC5748G/combined/flash/SingleElf_MPC5748G.elf`
- `build/SingleElf_MPC5748G/SingleElf_MPC5748G_flash.hex`
- `build/SingleElf_MPC5748G/SingleElf_MPC5748G_flash.s19`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C SingleElf_MPC5748G flash
make -C SingleElf_MPC5748G verify
```

`flash` is `opensda flash --verify -d MPC5748G build/SingleElf_MPC5748G/SingleElf_MPC5748G_flash.hex`. `verify` is `opensda verify -d MPC5748G` on that HEX. Programming erases the MPC code-flash module.


## Expected Behavior

- This project combines initialization and support for all cores built into a single ELF executable.
- This is the interrupt controller configuration file.
- =========================================================================
- ========================================================================
- This is a generic base template for all core exceptions, excluding
- IVOR4 exceptions which have seperate handler

## Implementation

- `SingleElf_MPC5748G/src/MPC57xx__Interrupt_Init.c`
- `SingleElf_MPC5748G/src/Vector0.c`
- `SingleElf_MPC5748G/src/Vector1.c`
- `SingleElf_MPC5748G/src/Vector2.c`
- `SingleElf_MPC5748G/src/flashrchw.c`
- `SingleElf_MPC5748G/src/intc_sw_handlers.S`
- `SingleElf_MPC5748G/src/intc_sw_handlers1.S`
- `SingleElf_MPC5748G/src/intc_sw_handlers2.S`
- `SingleElf_MPC5748G/src/single_Z2_2.c`
- `SingleElf_MPC5748G/src/single_Z4_0.c`
- `SingleElf_MPC5748G/src/single_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `SingleElf_MPC5748G/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
