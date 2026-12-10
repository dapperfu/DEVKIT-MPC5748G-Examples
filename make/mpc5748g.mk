# MPC5748G (DEVKIT-MPC5748G) code-generation flags.
# Core 0 and core 1 are e200z4 (map cpu e200z4251n3, hard-float).
# Core 2 is e200z2 (map cpu e200z210n3). This clang accepts -mcpu=e200z210n3
# and then rejects every VLE opcode, because that name has no instruction
# reference in the compiler. Soft-float code is compiled and linked as
# e200z4251n3 with -msoft-float so the e200z2 ABI is unchanged.
# The same ARCH is used to compile and to link.

include $(REPO_ROOT)/make/map.mk

MAP_CPU   := $(call map_val,cpu,$(CORE))
MAP_FLOAT := $(call map_val,float,$(CORE))
MAP_FLASH := $(call map_val,flash,$(CORE))
MAP_SRAM  := $(call map_val,sram,$(CORE))
MAP_MODE  := $(call map_val,mode,$(CORE))
MAP_KIND  := $(call map_val,kind,$(CORE))
MAP_FAMILY := $(call map_val,family,$(CORE))
MAP_DIR   := $(call map_val,dir,$(CORE))

ifeq ($(MAP_KIND),)
$(error no core map entry for $(EXAMPLE) core $(CORE))
endif

KIND := $(MAP_KIND)

ifeq ($(MAP_CPU),e200z210n3)
ARCH_CPU := e200z4251n3
ARCH_FLOAT := -msoft-float -Wno-missing-multilib
else
ARCH_CPU := $(MAP_CPU)
ifeq ($(MAP_FLOAT),hard)
ARCH_FLOAT := -mhard-float
else
ARCH_FLOAT := -msoft-float -Wno-missing-multilib
endif
endif

ARCH := -mcpu=$(ARCH_CPU) -mvle $(ARCH_FLOAT)

ifeq ($(MAP_FAMILY),a)
FAMDIR := family_a
else
FAMDIR := $(MAP_FAMILY)
endif

DEFS := -DMPC574xG -DTURN_ON_CPU0 -DTURN_ON_CPU1 -DTURN_ON_CPU2 -DDEBUG_SECONDARY_CORES
ifneq ($(filter freertos freertos_% devkit_can devkit_tcp,$(EXAMPLE)),)
DEFS += -DCORE_INDEX=$(CORE)
ifeq ($(EXAMPLE),freertos_roundrobin)
DEFS += -DAPP_ID=2
else ifeq ($(EXAMPLE),freertos_pcp)
DEFS += -DAPP_ID=3
else ifeq ($(EXAMPLE),freertos_benchmark)
DEFS += -DAPP_ID=4
else
DEFS += -DAPP_ID=0
endif
endif
FLASH_DEFS := $(DEFS) -DSTART_FROM_FLASH
RAM_DEFS := $(DEFS)

CSTD := -std=c89 -Wall -Wextra -Werror -ffreestanding -fno-builtin -g -O0 \
	-ffunction-sections -fdata-sections -fsigned-char --no-default-config

ifneq ($(filter freertos freertos_% devkit_can devkit_tcp,$(EXAMPLE)),)
CSTD := -std=gnu11 -Wall -Wextra -Wno-unused-parameter -Wno-unused-function \
	-ffreestanding -fno-builtin -g -O0 -ffunction-sections -fdata-sections \
	-fsigned-char --no-default-config \
	-isystem /opt/e200-toolchain/lib/llvm/lib/clang/24/include
endif

FLASH_CFLAGS := $(CSTD) $(FLASH_DEFS)
RAM_CFLAGS := $(CSTD) $(RAM_DEFS)

ASM_BASE := -x assembler-with-cpp -Wall -g -O0 -ffunction-sections -fdata-sections \
	--no-default-config -include $(REPO_ROOT)/make/powerpc-regnames.h
ifeq ($(KIND),core)
ASM_HW := -DHW_INIT
else
ASM_HW :=
endif
FLASH_ASMFLAGS := $(ASM_BASE) $(ASM_HW) $(FLASH_DEFS)
RAM_ASMFLAGS := $(ASM_BASE) $(ASM_HW) $(RAM_DEFS)

INCLUDES := -I$(REPO_ROOT)/$(MAP_DIR)/include
ifneq ($(wildcard $(REPO_ROOT)/common/include/$(FAMDIR)),)
INCLUDES += -I$(REPO_ROOT)/common/include/$(FAMDIR)
endif
INCLUDES += -I$(REPO_ROOT)/common/include
ifneq ($(filter freertos freertos_% devkit_can devkit_tcp,$(EXAMPLE)),)
INCLUDES += -I$(REPO_ROOT)/common/freertos/libc -I$(REPO_ROOT)/common/freertos \
	-I$(REPO_ROOT)/third_party/FreeRTOS-Kernel/include
endif

ifeq ($(KIND),singleelf)
SINGLEELF := 1
OUTNAME := combined
else
SINGLEELF := 0
OUTNAME := core$(CORE)
endif

FLASH_LDDEFS := -DLAYOUT_FLASH=1 -DFLASH_ORG=$(MAP_FLASH) -DSRAM_BASE=$(MAP_SRAM) -DSINGLEELF=$(SINGLEELF)
RAM_LDDEFS := -DLAYOUT_RAM=1 -DSRAM_BASE=$(MAP_SRAM) -DSINGLEELF=$(SINGLEELF)

LDFLAGS := --no-default-config -fuse-ld=lld -nostdlib -Wl,--gc-sections

DEVICE := MPC5748G
