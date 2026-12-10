# i2c

## Overview

DEVKIT-MPC5748G board: I2C Master-Slave Example
Initializes the I2C_1 in master mode and I2C_2 in slave mode
Master sends the address and data and Slave receives both
the address and the data
Provide a pull-up of 3.3V via pull-up register(10k) to both
SCL and SDA lines

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| I2C | I2C_1 master and I2C_2 slave |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `i2c/i2c_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `i2c/i2c_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `i2c/i2c_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `i2c.c: SIUL2.MSCR[PE1].B.OBE = 1;`
- `i2c.c: SIUL2.MSCR[PE1].B.ODE = 1;`
- `i2c.c: SIUL2.MSCR[PE1].B.IBE = 1;`
- `i2c.c: SIUL2.MSCR[PE1].B.PUS = 0;`
- `i2c.c: SIUL2.MSCR[PE1].B.PUE = 1;`
- `i2c.c: SIUL2.MSCR[PE1].B.SSS = 3;`
- `i2c.c: SIUL2.MSCR[PE0].B.OBE = 1;`
- `i2c.c: SIUL2.MSCR[PE0].B.ODE = 1;`
- `i2c.c: SIUL2.MSCR[PE0].B.IBE = 1;`
- `i2c.c: SIUL2.MSCR[PE0].B.PUS = 0;`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C i2c
make -C i2c size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C i2c/i2c_Z4_1`.

- `build/i2c/coreN/flash/i2c.elf` and `build/i2c/coreN/ram/i2c.elf`
- `build/i2c/i2c_flash.hex`
- `build/i2c/i2c_flash.s19`
- `build/i2c/i2c_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C i2c flash
make -C i2c verify
```

`flash` programs `build/i2c/i2c_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Initializes the I2C_1 in master mode and I2C_2 in slave mode
- Master sends the address and data and Slave receives both
- the address and the data
- Provide a pull-up of 3.3V via pull-up register(10k) to both
- SCL and SDA lines
- Created on: Mar 31, 2016

## Implementation

- `i2c/i2c_Z4_1/src/i2c.c`
- `i2c/i2c_Z4_1/src/i2c_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `i2c/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
