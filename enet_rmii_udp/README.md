# enet_rmii_udp

## Overview

MPC5748G-LCEVB board: ENet RMII UDP example
*Continuously transmits the UDP packets of length 2
*Llistens to the input packets using receive interrupt

Target is the MPC5748G on DEVKIT-MPC5748G: e200z4 boot core, e200z4 second core, e200z2 third core. Images are built with `powerpc-unknown-eabi-clang` from `PATH`.

## Peripherals

| Peripheral | Role in this example |
| --- | --- |
| INTC | Hardware or software interrupt |
| ENET | RMII UDP |

## Hardware

| Core | Directory | CPU | FP ABI | Flash load | SRAM |
| --- | --- | --- | --- | --- | --- |
| 0 | `enet_rmii_udp/enet_rmii_udp_Z4_1` | e200z4 | hard-float | `0x01000000` | `0x40000000` |
| 1 | `enet_rmii_udp/enet_rmii_udp_Z4_2` | e200z4 | hard-float | `0x011D0000` | `0x40040000` |
| 2 | `enet_rmii_udp/enet_rmii_udp_Z2_3` | e200z2 | soft-float | `0x013A0000` | `0x40080000` |

- `ENET_UDP_Driver.c: SIUL2.MSCR[PF14].B.SSS = 4;`
- `ENET_UDP_Driver.c: SIUL2.MSCR[PF14].B.OBE = 1;`
- `ENET_UDP_Driver.c: SIUL2.MSCR[PF14].B.SRC = 3;`
- `ENET_UDP_Driver.c: SIUL2.MSCR[PF14].B.IBE = 1;`
- `ENET_UDP_Driver.c: SIUL2.MSCR[PG0].B.SSS = 3;`
- `ENET_UDP_Driver.c: SIUL2.MSCR[PG0].B.OBE = 1;`
- `ENET_UDP_Driver.c: SIUL2.MSCR[PG0].B.SRC = 3;`
- `ENET_UDP_Driver.c: SIUL2.MSCR[PG0].B.PUE = 1;`
- `ENET_UDP_Driver.c: SIUL2.MSCR[PH2].B.SSS = 4;`
- `ENET_UDP_Driver.c: SIUL2.MSCR[PH2].B.OBE = 1;`

## Build

`make check-toolchain` confirms `powerpc-unknown-eabi-clang`, `ld.lld`, `llvm-objcopy`, `llvm-objdump`, `llvm-size`, and `llvm-nm`, then compiles a VLE hard-float and soft-float probe. Host clang and GCC are not used.

```
make -C enet_rmii_udp
make -C enet_rmii_udp size
```

That builds every core, then merges flash and RAM images. One core still builds alone, for example `make -C enet_rmii_udp/enet_rmii_udp_Z4_1`.

- `build/enet_rmii_udp/coreN/flash/enet_rmii_udp.elf` and `build/enet_rmii_udp/coreN/ram/enet_rmii_udp.elf`
- `build/enet_rmii_udp/enet_rmii_udp_flash.hex`
- `build/enet_rmii_udp/enet_rmii_udp_flash.s19`
- `build/enet_rmii_udp/enet_rmii_udp_flash.bin`

`V=1` prints compiler and linker commands. The second `make` does not rebuild objects when sources and flags are unchanged.

## Flash

```
make -C enet_rmii_udp flash
make -C enet_rmii_udp verify
```

`flash` programs `build/enet_rmii_udp/enet_rmii_udp_flash.hex` with `opensda flash --verify -d MPC5748G`. `verify` compares the target with that HEX and does not erase. The current OpenSDA server erases the whole MPC code-flash module on program, so other applications in that module are lost. A per-core HEX is only that core. Program from this directory so core 0 (`0x01000000`), core 1 (`0x011D0000`), and core 2 (`0x013A0000`) are in one image, with the boot header at `0x00FA0000`.


## Expected Behavior

- Continuously transmits the UDP packets of length 2
- Llistens to the input packets using receive interrupt
- Created on: Oct 11, 2014
- Modified: April, 2015
- PLATFORM:	 MPC5748G-LCEVB
- DESCRIPTION:  Example continuously transmits the UDP packets of length 2

## Implementation

- `enet_rmii_udp/enet_rmii_udp_Z4_1/src/ENET_UDP_Driver.c`
- `enet_rmii_udp/enet_rmii_udp_Z4_1/src/enet_rmii_udp_Z4_1.c`
- `enet_rmii_udp/enet_rmii_udp_Z4_1/src/intc_SW_mode_isr_vectors_MPC5748G.c`
- `enet_rmii_udp/enet_rmii_udp_Z4_1/src/mode.c`

Shared startup, interrupt vectors, and `common/linker/core.ld.S` are linked in. Core 0's `hw_init` releases core 1 at `0x011D0000` and core 2 at `0x013A0000` when `TURN_ON_CPU1` and `TURN_ON_CPU2` are set. Compile and link use the same `-mcpu` and float ABI from `make/mpc5748g.mk`. Core 2 is an e200z2 soft-float image. This clang has no VLE opcodes under `-mcpu=e200z210n3`, so that core is compiled and linked as `-mcpu=e200z4251n3 -mvle -msoft-float`. C flags stay `-std=c89 -ffreestanding -g -O0`.

## References

- `enet_rmii_udp/description.txt`
- `make/cores.txt`
- `common/linker/core.ld.S`
- NXP MPC5748G Reference Manual
- DEVKIT-MPC5748G schematic for the pad numbers cited above
