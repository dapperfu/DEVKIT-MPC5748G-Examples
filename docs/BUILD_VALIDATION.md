# Build validation

This checkout is **DEVKIT-MPC5748G-Examples** for the **MPC5748G** (two e200z4 cores and one e200z2). It is not the MPC5744P board named in the reorganization plan. Nothing was renamed to MPC5744P. OpenSDA is invoked with `-d MPC5748G` because the tool's default device is MPC5744P.

| Item | Value |
| --- | --- |
| Git commits | `4813c4b` Make tree, `9a2085a` Eclipse removal, `5058c64` CMake removal, `cd7c90e` READMEs, `a24b09b` gitignore and this report |
| Compiler | `powerpc-unknown-eabi-clang` 24.0.0git (`70158ca7a5f5d39a82010a00dd68ca377505f6f9`), on `PATH` |
| Linker / objcopy | `powerpc-unknown-eabi-ld.lld`, `powerpc-unknown-eabi-llvm-objcopy` |
| opensda | 0.1.0 (`opensda flash --verify`, `opensda verify`) |
| Hardware | Not performed. `lsusb` showed no OpenSDA or P&E probe. |

`make check-toolchain` found the LLVM e200 binaries and compiled a VLE hard-float probe (`-mcpu=e200z4251n3 -mvle -mhard-float`) and a soft-float probe. `make -j8` built all 22 examples. `make test` accepted every merged flash S-record (boot header `0x00FA0000` and, for tri-core images, `0x01000000`, `0x011D0000`, `0x013A0000`). A second `make` in a core directory did not recompile objects. `make -C hello -n flash` prints `opensda flash --verify -d MPC5748G` and does not program.

Each boot ELF is PowerPC, entry `0x01000000`, no undefined symbols, VLE (`e_` / `se_` and section flag `AXV`), with `.rchw` at `0x00FA0000` and the three reset-vector sections. Core 2 entry is `0x013A0000`. SingleElf is one ELF at `0x01000000`.

Flash column is the dry-run of `make -n flash` from the example directory. It is not a device program. Hardware was not run, so compile success is not board success.

| Example | Build | ELF | Flash | Hardware |
| --- | --- | --- | --- | --- |
| SingleElf_MPC5748G | pass | pass | dry-run | not performed |
| adc | pass | pass | dry-run | not performed |
| bctu_pit_adc | pass | pass | dry-run | not performed |
| edma | pass | pass | dry-run | not performed |
| emios | pass | pass | dry-run | not performed |
| enet_rmii_udp | pass | pass | dry-run | not performed |
| flash_rw | pass | pass | dry-run | not performed |
| flexcan_dma_receive | pass | pass | dry-run | not performed |
| flexcan_receive | pass | pass | dry-run | not performed |
| flexcan_transmit | pass | pass | dry-run | not performed |
| hello | pass | pass | dry-run | not performed |
| hello_pll | pass | pass | dry-run | not performed |
| hello_pll_interrupt | pass | pass | dry-run | not performed |
| i2c | pass | pass | dry-run | not performed |
| linflexd_lin | pass | pass | dry-run | not performed |
| linflexd_uart | pass | pass | dry-run | not performed |
| lp_stop | pass | pass | dry-run | not performed |
| reg_protection | pass | pass | dry-run | not performed |
| sema4 | pass | pass | dry-run | not performed |
| smpu | pass | pass | dry-run | not performed |
| spi | pass | pass | dry-run | not performed |
| spi_dma | pass | pass | dry-run | not performed |

## Conflicts left in place

- Core 2 is an e200z2 soft-float core (`e200z210n3` in `make/cores.txt`). This clang accepts that `-mcpu` name and then rejects VLE opcodes. `make/mpc5748g.mk` compiles and links it as `-mcpu=e200z4251n3 -mvle -msoft-float`. The ABI stays soft-float.
- No Rust examples are in the tracked tree.
- Firmware that arrived under `DEVKIT-MPC5748G/samples/` is now a set of top-level examples (`devkit_startup`, `devkit_can`, `devkit_tcp`, and the `freertos_*` samples). They build with `powerpc-unknown-eabi-clang`. Board PDFs remain under `DEVKIT-MPC5748G/doc/`.
- OpenSDA erases the MPC code-flash module on program. The repository Makefile refuses `make flash` so it cannot program every example in one step.
