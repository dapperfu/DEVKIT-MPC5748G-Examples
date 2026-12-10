# Shared entry for one core image.
# The project Makefile sets EXAMPLE, CORE, and REPO_ROOT.
include $(REPO_ROOT)/make/common.mk
include $(REPO_ROOT)/make/flash.mk

help:
	@printf '%s\n' \
	  'all            flash and RAM images (default)' \
	  'elf hex bin s19' \
	  'flash          program this core HEX (erases the MPC flash module)' \
	  'verify         compare target memory with this core HEX' \
	  'clean rebuild size disassembly symbols check-toolchain help' \
	  'V=1            print full tool commands'
