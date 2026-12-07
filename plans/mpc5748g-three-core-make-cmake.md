---
name: MPC5748G three-core build
overview: Add shared Make and CMake builds that compile every MPC5748G example for all three cores with powerpc-unknown-eabi-clang, then merge each trio into one S-record and one HEX file. Platform copies move into one common tree, and the per-core build files are generated from a single core map.
todos:
  - id: save-plan
    content: Save this plan to plans/mpc5748g-three-core-make-cmake.md and commit that file.
    status: in_progress
  - id: core-map
    content: Add the core map for all three cores (e200z4a, e200z4b, e200z2), including folder aliases, CPU flags, and flash/RAM addresses.
    status: pending
  - id: common-tree
    content: Move duplicate platform files into common/, one copy per distinct content and per core where the core differs. Leave example-unique sources in place. Delete the relocated copies.
    status: pending
  - id: linker-template
    content: Add one lld-compatible linker template that emits flash and RAM scripts for all three cores, and prove it on hello.
    status: pending
  - id: shared-recipes
    content: Add mk/core.mk and cmake/core.cmake with the clang/lld recipes, C89 flags, and the deviation list.
    status: pending
  - id: generate-wrappers
    content: Add tools/gen-build.sh and generate a thin Makefile and CMakeLists.txt in every core directory, plus the top-level Makefile and CMakeLists.txt.
    status: pending
  - id: merge-and-run
    content: Merge each example's three flash images and three RAM images to S-record and HEX with srec_cat. Add run, test, format, lint, and help targets.
    status: pending
  - id: verify-all
    content: Build all 21 examples and SingleElf, and confirm every merged flash image contains all three cores.
    status: pending
isProject: false
---

# MPC5748G three-core Make and CMake

Every example is built for all three cores. A build that produces fewer than three images is a failed build.

The three cores, taken from the example comments and the linker addresses, are:

- Core 0, `e200z4a`, boot core. Flash text `0x01000000`, SRAM `0x40000000`. Folders named `Z4_1` in most examples, `Z4_0` in flexcan and smpu, `single_Z4_0.c` in SingleElf.
- Core 1, `e200z4b`. Flash text `0x011D0000`, SRAM `0x40040000`. Folders named `Z4_2`, or `Z4_1` in flexcan and smpu, `single_Z4_1.c` in SingleElf.
- Core 2, `e200z2`. Flash text `0x013A0000`, SRAM `0x40080000`. Folders named `Z2_3` or `Z2`, `single_Z2_2.c` in SingleElf.

Those folder names are aliases. They are not extra cores. Clang flags follow the selected n3 names, with both Z4 cores still linked as separate images:

- Core 0 and core 1: `-mcpu=e200z4251n3 -mvle -mhard-float`
- Core 2: `-mcpu=e200z210n3 -mvle -msoft-float`

Compiler is `/opt/e200-toolchain/bin/powerpc-unknown-eabi-clang`, overridable with `${CC}`. Linker is `powerpc-unknown-eabi-ld.lld` from that same toolchain. If lld rejects a GNU ld script construct, change the shared script until lld accepts it.

```mermaid
flowchart LR
  coreMap[coreMap]
  gen[genBuild]
  core0[core0_e200z4a]
  core1[core1_e200z4b]
  core2[core2_e200z2]
  merge[srec_cat]
  coreMap --> gen
  gen --> core0
  gen --> core1
  gen --> core2
  core0 --> merge
  core1 --> merge
  core2 --> merge
```

## Decisions already made

- Merge artifact: Motorola S-record and Intel HEX, via `powerpc-unknown-eabi-llvm-objcopy` and the installed `srec_cat`.
- Layout: a thin `Makefile` and `CMakeLists.txt` in every core directory, plus a top-level [Makefile](Makefile).
- One core-map file is the source of truth. A generator writes the thin wrappers.
- Scope: all 21 tri-core examples and [SingleElf_MPC5748G](SingleElf_MPC5748G).
- Flash and RAM for every core of every example.
- Default flags are `-std=c89 -Wall -Wextra -Werror -ffreestanding -g -O0`. Vendor files that cannot be parsed that way get a written deviation, one line each: path, replacement flag, reason. New files get no deviations.
- `make run` builds and merges, then runs `${MPC5748G_FLASH_CMD}` when that variable is set, passing the merged flash S-record. When it is unset, the target prints the S-record and HEX paths.
- Platform files that are copies move under `common/`. Example application sources stay with that example.

## Shared tree

Deduplicate by content, not by rewriting sources:

- Byte-identical files become one file under `common/`. [derivative.h](hello/hello_Z4_1/include/derivative.h) is one of these (64 copies, 1 hash). `libs.ld` is empty everywhere and is not carried forward.
- Files that differ only by core land in `common/core0`, `common/core1`, and `common/core2`. This includes `mem.ld` origins, `intc_sw_handlers.S` (one group per core), and the RAM layout from [57xx_ram.ld](flexcan_receive/flexcan_receive_Z4_0/Project_Settings/Linker_Files/57xx_ram.ld).
- A second family (flexcan's smaller `MPC5748G.h`, its startup, its vectors) is kept as its own copy under `common/`, still once per distinct hash.
- A file that is unique to one example stays in that example. That includes SingleElf's own `flashrchw.c`, `startup.S`, and handlers, plus the one-off interrupt tables in `enet_rmii_udp`, `hello_pll_interrupt`, `reg_protection`, and `smpu`.
- `flashrchw.c` is linked into core 0 only. Core 1 and core 2 are still fully compiled and linked. The chip has one reset header, owned by the boot core. Reset words stay the fixed boot-core values: core 0 at `0x00FA0010` = `0x01000000`, core 1 at `0x00FA0014` = `0x011D0000`, core 2 at `0x00FA0004` = `0x013A0000`.
- Every per-core `startup.S` ends in `e_bl hw_init` then `e_bl main`. `hw_init` exists only in the boot application. Core 1 and core 2 get a shared empty `hw_init` stub so those two images link. The stub is new code and follows C89 with no deviation entry.
- Family A startup uses `.section .startup, "ax"`. Clang's VLE assembler needs the VLE section flag that SingleElf already uses (`.section .startup, "axv"`). The shared startup copy gets that flag. Do not rewrite the rest of the file.
- `intc_sw_handlers.S` differs by core only in the INTC registers. Keep one copy per core: core 0 `IACKR 0xFC040020` / `EOIR 0xFC040030`, core 1 `0xFC040024` / `0xFC040034`, core 2 `0xFC040028` / `0xFC040038`. Leave the `reg_protection` and `smpu` boot-core copies that append `IVOR1` / `IVOR2` handlers with those examples.
- Quote every source path. `hello_pll` and `hello_pll_interrupt` filenames contain `+`.

One linker script template, preprocessed with `powerpc-unknown-eabi-clang -E -P`, emits flash and RAM scripts for each core. Flash keeps the existing RCHW and reset-vector windows at `0x00FA0000` and the three text origins above. RAM places that core's sections in its own 256K SRAM and emits no RCHW. Only `smpu` has a real `Debug_RAM` configuration today; flexcan has `57xx_ram.ld` on disk but no RAM build. Every example, all three cores, still gets a RAM link from this template. The per-core `sections.ld` copies differ only by a `RCHW2_n` comment, so the template replaces them.

## Build files

[tools/gen-build.sh](tools/gen-build.sh) reads the core map and writes only the thin wrappers. Recipes live in one place:

- [mk/core.mk](mk/core.mk) compiles and links one core for flash and for RAM. Real file targets are the ELF files. Variables use `${VAR}`. Match the S32DS Debug defines on every core: `-DMPC574xG -DSTART_FROM_FLASH -DTURN_ON_CPU0 -DTURN_ON_CPU1 -DTURN_ON_CPU2 -DDEBUG_SECONDARY_CORES`, plus `-ffunction-sections -fdata-sections -fsigned-char` and link `--gc-sections`. RAM builds omit `-DSTART_FROM_FLASH`. Do not add the EWL include path or `ewl_c9x_noio`; that library is not in the tree, and `libs.ld` is an empty `GROUP()`. Include `common/` headers and that example's remaining `include/` directory.
- [cmake/core.cmake](cmake/core.cmake) does the same work for the per-core `CMakeLists.txt`.
- The top-level [Makefile](Makefile) and [CMakeLists.txt](CMakeLists.txt) build all three cores of every example, then merge.

Per example, flash merge inputs are exactly the three flash ELFs, and RAM merge inputs are exactly the three RAM ELFs. `srec_cat` writes `<example>_flash.s19`, `<example>_flash.hex`, `<example>_ram.s19`, and `<example>_ram.hex` under `build/<example>/`. The merge target fails if any of the three inputs is missing.

Top-level Makefile targets: `build`, `clean`, `run`, `test`, `format`, `lint`, `help`. CMake exposes `build`, `test`, `format`, `lint`, and `run`. CMake clean is the built-in clean of the `build/` directory. `test` runs `srec_info` and checks that each merged flash image contains core 0, core 1, core 2, and the boot RCHW address.

`format` runs clang-format on files this work adds. `lint` runs cppcheck with the MISRA addon on those same files. Vendor paths listed in [common/c-deviations](common/c-deviations) are excluded from both, with the reason in that file. A root [.clang-format](.clang-format) is added for the new files.

SingleElf is not a fourth core layout. Its three `src` files are core 0, core 1, and core 2. They are all compiled. Because that sample is already written as one linked image, its three objects are linked together and then converted to S-record and HEX, instead of three separate ELFs.

Output stays in `build/`. `plans/` is not gitignored.

## Git rules during execution

This overrides the usual "do not commit unless asked" behavior, because the project git rules require it.

- Set the repo-local `user.name` and `user.email` as required by [.cursor/rules/git/user-config.mdc](.cursor/rules/git/user-config.mdc). Do not change `--global`.
- There is no `upstream` remote. Fetch `origin` before committing. Do not invent an upstream.
- One atomic commit per created file, with the message format in [.cursor/rules/git/commit-format.mdc](.cursor/rules/git/commit-format.mdc). No `Requirements:` section, because the tree has no `.sdoc` files.
- A TODO checkoff in the plan file is committed together with the change that completes it.
- Commit by path so the already-staged `.cursor/rules` submodule and `.gitmodules` are not swept into these commits.
- Push to `origin` after each commit. `origin` is `git@github.com:dapperfu/DEVKIC-MPC5748G-Examples.git`.

## First implementation check

Bring up `hello` for all three cores, flash and RAM, and merge it, before generating the remaining examples. Fix the shared linker script against lld on that trio. Then generate the rest and run `make test`.
