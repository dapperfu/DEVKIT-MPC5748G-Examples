# linflexd_uart

## Overview

DEVKIT-MPC5748G board: LINFlexD UART example
*FINFlexD_1 is configured in UART mode
*Receives the message from TX pin and
 sends the same data back to RX pin
*openSDA micro-usb is used to connect
 to computer terminal (e.g. Putty,Tera Term)

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| FlexCAN 0 | CAN0 transmit or receive |
| LINFlexD | LIN or UART |
| LINFlexD UART | OpenSDA USB serial |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `linflexd_uart/linflexd_uart_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `linflexd_uart/linflexd_uart_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `linflexd_uart/linflexd_uart_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `linflexd_uart.c: SIUL2.MSCR[PC8].B.SSS = 1;        /* Pad PC8: Source signal is LIN2_TX  */`
- `linflexd_uart.c: SIUL2.MSCR[PC8].B.OBE = 1;        /* Pad PC8: OBE=1. */`
- `linflexd_uart.c: SIUL2.MSCR[PC8].B.SRC = 3;        /* Pad PC8: Full strength slew rate */`
- `linflexd_uart.c: SIUL2.MSCR[PC9].B.IBE = 1;        /* Pad PC9: Enable pad for input */`
- `linflexd_uart.c: SIUL2.MSCR[PC6].B.SSS = 1;        /* Pad PC6: Source signal is LIN1_TX  */`
- `linflexd_uart.c: SIUL2.MSCR[PC6].B.OBE = 1;        /* Pad PC6: OBE=1. */`
- `linflexd_uart.c: SIUL2.MSCR[PC6].B.SRC = 3;        /* Pad PC6: Full strength slew rate */`
- `linflexd_uart.c: SIUL2.MSCR[PC7].B.IBE = 1;        /* Pad PC7: Enable pad for input */`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C linflexd_uart
make -C linflexd_uart size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C linflexd_uart/linflexd_uart_Z4_1`.

- `build/linflexd_uart/coreN/flash/linflexd_uart.elf` and `build/linflexd_uart/coreN/ram/linflexd_uart.elf`
- `build/linflexd_uart/linflexd_uart_flash.hex`
- `build/linflexd_uart/linflexd_uart_flash.s19`
- `build/linflexd_uart/linflexd_uart_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C linflexd_uart flash
make -C linflexd_uart verify
```

`flash` programs `build/linflexd_uart/linflexd_uart_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- FINFlexD_1 is configured in UART mode
- Receives the message from TX pin and
- sends the same data back to RX pin
- openSDA micro-usb is used to connect
- to computer terminal (e.g. Putty,Tera Term)
- PLATFFORM: DEVKIT-MPC5748G

## Implementation

- `linflexd_uart/linflexd_uart_Z4_1/src/linflexd_uart.c`
- `linflexd_uart/linflexd_uart_Z4_1/src/linflexd_uart_Z4_1.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `linflexd_uart/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
