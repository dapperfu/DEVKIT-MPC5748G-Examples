# One firmware example. Builds every core directory, then merges the
# flash-resident image. make flash programs that merged image only.

include $(REPO_ROOT)/make/toolchain.mk
include $(REPO_ROOT)/make/map.mk

KIND := $(call map_val,kind,0)
ifeq ($(KIND),)
KIND := $(call map_val,kind,all)
endif

MERGED_DIR := $(REPO_ROOT)/build/$(EXAMPLE)
MERGED_HEX := $(MERGED_DIR)/$(EXAMPLE)_flash.hex
MERGED_S19 := $(MERGED_DIR)/$(EXAMPLE)_flash.s19
MERGED_BIN := $(MERGED_DIR)/$(EXAMPLE)_flash.bin
FLASH_IMAGE := $(MERGED_HEX)
DEVICE := MPC5748G

ifeq ($(KIND),singleelf)
D0 := $(REPO_ROOT)/$(call map_val,dir,all)
CORE_IMAGES := image-0
ELFS := $(MERGED_DIR)/combined/flash/$(EXAMPLE).elf
else
D0 := $(REPO_ROOT)/$(call map_val,dir,0)
D1 := $(REPO_ROOT)/$(call map_val,dir,1)
D2 := $(REPO_ROOT)/$(call map_val,dir,2)
CORE_IMAGES := image-0 image-1 image-2
ELFS := $(MERGED_DIR)/core0/flash/$(EXAMPLE).elf \
	$(MERGED_DIR)/core1/flash/$(EXAMPLE).elf \
	$(MERGED_DIR)/core2/flash/$(EXAMPLE).elf
endif

.PHONY: all elf hex bin s19 cores merge-images image-0 image-1 image-2 \
	clean rebuild size disassembly symbols test
.DEFAULT_GOAL := all

image-0:
	+$(MAKE) -C $(D0) all
image-1:
	+$(MAKE) -C $(D1) all
image-2:
	+$(MAKE) -C $(D2) all

cores: $(CORE_IMAGES)

merge-images: cores
	@need=0; \
	for e in $(ELFS); do \
	  if [ ! -f $(MERGED_HEX) ] || [ "$$e" -nt $(MERGED_HEX) ]; then need=1; fi; \
	done; \
	if [ "$$need" -eq 1 ]; then \
	  $(REPO_ROOT)/make/merge-one.sh $(EXAMPLE) flash; \
	  $(REPO_ROOT)/make/merge-one.sh $(EXAMPLE) ram; \
	fi

$(MERGED_HEX): merge-images
	@test -f $(MERGED_HEX)

all: $(MERGED_HEX)
elf: cores
hex: $(MERGED_HEX)
bin: $(MERGED_HEX)
	@test -f $(MERGED_BIN)
s19: $(MERGED_HEX)
	@test -f $(MERGED_S19)

size disassembly symbols:
	+$(MAKE) -C $(D0) $@
ifneq ($(KIND),singleelf)
	+$(MAKE) -C $(D1) $@
	+$(MAKE) -C $(D2) $@
endif

clean:
	rm -rf $(MERGED_DIR)

rebuild:
	+$(MAKE) clean
	+$(MAKE) all

test: all
	$(REPO_ROOT)/make/check-images.sh $(EXAMPLE)

include $(REPO_ROOT)/make/flash.mk

help:
	@printf '%s\n' \
	  'all            build every core and merge flash and RAM images' \
	  'elf            build the core ELFs' \
	  'hex bin s19    merged flash image' \
	  'flash          program the merged HEX with opensda --verify' \
	  'verify         compare target flash with the merged HEX' \
	  'clean rebuild size disassembly symbols test check-toolchain help' \
	  'OpenSDA erases the MPC code-flash module when it programs.' \
	  'V=1            print full tool commands'
