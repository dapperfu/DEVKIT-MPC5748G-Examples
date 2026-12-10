# Compile and link one core image, flash-resident and RAM.
# EXAMPLE, CORE, and REPO_ROOT are set by the project Makefile.

include $(REPO_ROOT)/make/toolchain.mk
include $(REPO_ROOT)/make/mpc5748g.mk

FLASH_BUILD := $(REPO_ROOT)/build/$(EXAMPLE)/$(OUTNAME)/flash
RAM_BUILD   := $(REPO_ROOT)/build/$(EXAMPLE)/$(OUTNAME)/ram

FLASH_ELF := $(FLASH_BUILD)/$(EXAMPLE).elf
RAM_ELF   := $(RAM_BUILD)/$(EXAMPLE).elf
FLASH_HEX := $(FLASH_BUILD)/$(EXAMPLE).hex
FLASH_BIN := $(FLASH_BUILD)/$(EXAMPLE).bin
FLASH_S19 := $(FLASH_BUILD)/$(EXAMPLE).s19
RAM_HEX   := $(RAM_BUILD)/$(EXAMPLE).hex
RAM_BIN   := $(RAM_BUILD)/$(EXAMPLE).bin
RAM_S19   := $(RAM_BUILD)/$(EXAMPLE).s19
FLASH_LST := $(FLASH_BUILD)/$(EXAMPLE).lst
FLASH_SYM := $(FLASH_BUILD)/$(EXAMPLE).sym

SOURCES := $(shell $(REPO_ROOT)/make/describe.sh $(EXAMPLE) $(CORE) flash sources)

src_rel = $(patsubst $(REPO_ROOT)/%,%,$(1))
obj_of = $(2)/obj/$(patsubst $(REPO_ROOT)/%,%,$(1)).o
devflags = $(shell awk -F '\t' -v s='$(patsubst $(REPO_ROOT)/%,%,$(1))' '$$1 == s { print $$2; exit }' $(REPO_ROOT)/common/c-deviations)

FLASH_OBJS := $(foreach s,$(SOURCES),$(call obj_of,$(s),$(FLASH_BUILD)))
RAM_OBJS   := $(foreach s,$(SOURCES),$(call obj_of,$(s),$(RAM_BUILD)))

.PHONY: force-rebuild-check
force-rebuild-check:

define flag_file
$(1): force-rebuild-check
	@mkdir -p $$(dir $(1))
	@printf '%s\n' '$(2)' > $(1).tmp
	@if cmp -s $(1).tmp $(1); then rm -f $(1).tmp; else mv $(1).tmp $(1); fi
endef

$(eval $(call flag_file,$(FLASH_BUILD)/.flags,$(CC) $(ARCH) $(FLASH_CFLAGS) $(FLASH_ASMFLAGS) $(INCLUDES)))
$(eval $(call flag_file,$(RAM_BUILD)/.flags,$(CC) $(ARCH) $(RAM_CFLAGS) $(RAM_ASMFLAGS) $(INCLUDES)))
$(eval $(call flag_file,$(FLASH_BUILD)/.link,$(CC) $(ARCH) $(LDFLAGS)))
$(eval $(call flag_file,$(RAM_BUILD)/.link,$(CC) $(ARCH) $(LDFLAGS)))
$(eval $(call flag_file,$(FLASH_BUILD)/.lddefs,$(FLASH_LDDEFS)))
$(eval $(call flag_file,$(RAM_BUILD)/.lddefs,$(RAM_LDDEFS)))

define compile_c
$(call obj_of,$(1),$(2)): $(1) $(2)/.flags
	@mkdir -p $(dir $(call obj_of,$(1),$(2)))
	@$(REQUIRE_TOOLS) $(CC)
	$(if $(filter 1,$(V)),,@printf '  [CC] %s\n' '$(call src_rel,$(1))')
	$(Q)$(CC) $(ARCH) $(3) $(call devflags,$(1)) $(INCLUDES) -I$(dir $(1)) -MMD -MP -c $(1) -o $(call obj_of,$(1),$(2))
endef

define compile_s
$(call obj_of,$(1),$(2)): $(1) $(2)/.flags
	@mkdir -p $(dir $(call obj_of,$(1),$(2)))
	@$(REQUIRE_TOOLS) $(CC)
	$(if $(filter 1,$(V)),,@printf '  [AS] %s\n' '$(call src_rel,$(1))')
	$(Q)$(CC) $(ARCH) $(3) $(INCLUDES) -I$(dir $(1)) -MMD -MP -c $(1) -o $(call obj_of,$(1),$(2))
endef

$(foreach s,$(filter %.c,$(SOURCES)),$(eval $(call compile_c,$(s),$(FLASH_BUILD),$(FLASH_CFLAGS))))
$(foreach s,$(filter %.S,$(SOURCES)),$(eval $(call compile_s,$(s),$(FLASH_BUILD),$(FLASH_ASMFLAGS))))
$(foreach s,$(filter %.c,$(SOURCES)),$(eval $(call compile_c,$(s),$(RAM_BUILD),$(RAM_CFLAGS))))
$(foreach s,$(filter %.S,$(SOURCES)),$(eval $(call compile_s,$(s),$(RAM_BUILD),$(RAM_ASMFLAGS))))

$(FLASH_BUILD)/core.ld: $(REPO_ROOT)/common/linker/core.ld.S $(FLASH_BUILD)/.lddefs
	@mkdir -p $(dir $@)
	@$(REQUIRE_TOOLS) $(CC)
	@if [ '$(V)' = '1' ]; then set -x; else printf '  [CC] %s\n' 'core.ld'; fi; \
	$(CC) -E -P -x c --no-default-config -Wno-missing-multilib $(FLASH_LDDEFS) -o $@ $<

$(RAM_BUILD)/core.ld: $(REPO_ROOT)/common/linker/core.ld.S $(RAM_BUILD)/.lddefs
	@mkdir -p $(dir $@)
	@$(REQUIRE_TOOLS) $(CC)
	@if [ '$(V)' = '1' ]; then set -x; else printf '  [CC] %s\n' 'core.ld'; fi; \
	$(CC) -E -P -x c --no-default-config -Wno-missing-multilib $(RAM_LDDEFS) -o $@ $<

$(FLASH_ELF): $(FLASH_OBJS) $(FLASH_BUILD)/core.ld $(FLASH_BUILD)/.link
	@mkdir -p $(dir $@)
	@$(REQUIRE_TOOLS) $(CC) $(LD)
	@if [ '$(V)' = '1' ]; then set -x; else printf '  [LD] %s\n' '$(notdir $@)'; fi; \
	$(CC) $(ARCH) $(LDFLAGS) -Wl,-T,$(FLASH_BUILD)/core.ld $(FLASH_OBJS) -o $@

$(RAM_ELF): $(RAM_OBJS) $(RAM_BUILD)/core.ld $(RAM_BUILD)/.link
	@mkdir -p $(dir $@)
	@$(REQUIRE_TOOLS) $(CC) $(LD)
	@if [ '$(V)' = '1' ]; then set -x; else printf '  [LD] %s\n' '$(notdir $@)'; fi; \
	$(CC) $(ARCH) $(LDFLAGS) -Wl,-T,$(RAM_BUILD)/core.ld $(RAM_OBJS) -o $@

define objcopy_one
$(2): $(1)
	@mkdir -p $$(dir $(2))
	@$(REQUIRE_TOOLS) $(OBJCOPY)
	@if [ '$(V)' = '1' ]; then set -x; else printf '  [OBJCOPY] %s\n' '$$(notdir $(2))'; fi; \
	$(OBJCOPY) -O $(3) $(1) $(2)
endef

$(eval $(call objcopy_one,$(FLASH_ELF),$(FLASH_HEX),ihex))
$(eval $(call objcopy_one,$(FLASH_ELF),$(FLASH_BIN),binary))
$(eval $(call objcopy_one,$(FLASH_ELF),$(FLASH_S19),srec))
$(eval $(call objcopy_one,$(RAM_ELF),$(RAM_HEX),ihex))
$(eval $(call objcopy_one,$(RAM_ELF),$(RAM_BIN),binary))
$(eval $(call objcopy_one,$(RAM_ELF),$(RAM_S19),srec))

.PHONY: all elf hex bin s19 clean rebuild size disassembly symbols
.DEFAULT_GOAL := all

all: $(FLASH_ELF) $(RAM_ELF) $(FLASH_HEX) $(FLASH_BIN) $(FLASH_S19) $(RAM_HEX) $(RAM_BIN) $(RAM_S19)
elf: $(FLASH_ELF)
hex: $(FLASH_HEX)
bin: $(FLASH_BIN)
s19: $(FLASH_S19)

size: $(FLASH_ELF) $(RAM_ELF)
	@$(REQUIRE_TOOLS) $(SIZE)
	@if [ '$(V)' = '1' ]; then set -x; else printf '  [SIZE] %s\n' '$(EXAMPLE) $(OUTNAME)'; fi; \
	$(SIZE) $(FLASH_ELF) $(RAM_ELF)

disassembly: $(FLASH_ELF)
	@$(REQUIRE_TOOLS) $(OBJDUMP)
	@if [ '$(V)' = '1' ]; then set -x; else printf '  [OBJDUMP] %s\n' '$(notdir $(FLASH_LST))'; fi; \
	$(OBJDUMP) -d $(FLASH_ELF) > $(FLASH_LST)
	@printf '%s\n' '$(FLASH_LST)'

symbols: $(FLASH_ELF)
	@$(REQUIRE_TOOLS) $(NM)
	@if [ '$(V)' = '1' ]; then set -x; else printf '  [NM] %s\n' '$(notdir $(FLASH_SYM))'; fi; \
	$(NM) -n $(FLASH_ELF) > $(FLASH_SYM)
	@printf '%s\n' '$(FLASH_SYM)'

clean:
	rm -rf $(FLASH_BUILD) $(RAM_BUILD)

rebuild:
	+$(MAKE) clean
	+$(MAKE) all

ifeq ($(KIND),singleelf)
MERGED_FLASH_HEX := $(REPO_ROOT)/build/$(EXAMPLE)/$(EXAMPLE)_flash.hex
all: $(MERGED_FLASH_HEX)
$(MERGED_FLASH_HEX): $(FLASH_ELF) $(RAM_ELF)
	$(REPO_ROOT)/make/merge-one.sh $(EXAMPLE) flash
	$(REPO_ROOT)/make/merge-one.sh $(EXAMPLE) ram
FLASH_IMAGE := $(MERGED_FLASH_HEX)
else
FLASH_IMAGE := $(FLASH_HEX)
endif

-include $(FLASH_OBJS:.o=.d)
-include $(RAM_OBJS:.o=.d)
