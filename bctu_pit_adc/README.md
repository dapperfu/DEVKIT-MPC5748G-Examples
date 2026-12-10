# bctu_pit_adc

## Overview

DEVKIT-MPC5748G board: Body Cross Trigger Unit Example
*When PIT timer crosses threshold, it signals the BCTU module
*BCTU Triggers the ADC to start single conversion

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| SIUL2 | User LEDs and pad configuration |
| PIT | Periodic interrupt timer |
| ADC | Analog conversion |
| BCTU | PIT triggers a conversion |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `bctu_pit_adc/bctu_pit_adc_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `bctu_pit_adc/bctu_pit_adc_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `bctu_pit_adc/bctu_pit_adc_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `adc.c: SIUL2.MSCR[PB4].B.APC = 1;    		/* PB4 = function ADC1_P[0] = ADC 1 channel 9 */`
- `bctu_pit_adc_Z4_1.c: SIUL2.MSCR[PA4].B.OBE = 1;   /* Port PA4 - LED 1 on NXP EVB */`
- `bctu_pit_adc_Z4_1.c: SIUL2.MSCR[PA0].B.OBE = 1;   /* Port PA0 - LED 2 on NXP EVB  */`
- `bctu_pit_adc_Z4_1.c: SIUL2.MSCR[PJ4].B.OBE = 1;   /* Port PJ4 - LED 3 on NXP EVB  */`
- `bctu_pit_adc_Z4_1.c: SIUL2.MSCR[PH5].B.OBE = 1;   /* Port PH5 - LED 4 on NXP EVB  */`
- `bctu_pit_adc_Z4_1.c: SIUL2.MSCR[PC4].B.OBE = 1;   /* Port PC4 - LED 5 on NXP EVB */`
- `bctu_pit_adc_Z4_1.c: SIUL2.MSCR[PH13].B.OBE = 1;  /* Port PF15 - LED 6 on NXP EVB  */`
- `bctu_pit_adc_Z4_1.c: SIUL2.MSCR[PA7].B.OBE = 1;   /* Port PA7 - LED 7 on NXP EVB  */`
- `bctu_pit_adc_Z4_1.c: SIUL2.MSCR[PA10].B.OBE = 1;  /* Port PA10 - LED 8 on NXP EVB  */`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C bctu_pit_adc
make -C bctu_pit_adc size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C bctu_pit_adc/bctu_pit_adc_Z4_1`.

- `build/bctu_pit_adc/coreN/flash/bctu_pit_adc.elf` and `build/bctu_pit_adc/coreN/ram/bctu_pit_adc.elf`
- `build/bctu_pit_adc/bctu_pit_adc_flash.hex`
- `build/bctu_pit_adc/bctu_pit_adc_flash.s19`
- `build/bctu_pit_adc/bctu_pit_adc_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C bctu_pit_adc flash
make -C bctu_pit_adc verify
```

`flash` programs `build/bctu_pit_adc/bctu_pit_adc_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- When PIT timer crosses threshold, it signals the BCTU module
- BCTU Triggers the ADC to start single conversion
- DESCRIPTION:  ADC module functions.
- 1.0	  J Cisneros          29 Jul 2013   Initial working version
- 1.1    S Mihalik/C Hillier 13 Jan 2014   Code modifications
- 1.2	  K Shah			  03 Mar 2016   Code modifications

## Implementation

- `bctu_pit_adc/bctu_pit_adc_Z4_1/src/adc.c`
- `bctu_pit_adc/bctu_pit_adc_Z4_1/src/bctu_pit_adc_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `bctu_pit_adc/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
