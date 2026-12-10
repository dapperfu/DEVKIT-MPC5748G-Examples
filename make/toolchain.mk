# System LLVM e200 EABI tools. Names are the ones installed on PATH.
# There is no fallback to host clang, GCC, or an IDE compiler.

CC      := powerpc-unknown-eabi-clang
CXX     := powerpc-unknown-eabi-clang++
LD      := powerpc-unknown-eabi-ld.lld
OBJCOPY := powerpc-unknown-eabi-llvm-objcopy
OBJDUMP := powerpc-unknown-eabi-llvm-objdump
SIZE    := powerpc-unknown-eabi-llvm-size
NM      := powerpc-unknown-eabi-llvm-nm
AR      := powerpc-unknown-eabi-llvm-ar

E200_BINS := $(CC) $(CXX) $(LD) $(OBJCOPY) $(OBJDUMP) $(SIZE) $(NM) $(AR)

REQUIRE_TOOLS := $(REPO_ROOT)/make/require-tools.sh

ifeq ($(V),1)
Q :=
else
Q := @
endif

.PHONY: check-toolchain
check-toolchain:
	@$(REQUIRE_TOOLS) $(E200_BINS)
	@printf '%s\n' "CC=$$(command -v $(CC))"
	@$(CC) --version | head -n 1
	@printf '%s\n' "OBJCOPY=$$(command -v $(OBJCOPY))"
	@printf '%s\n' "LD=$$(command -v $(LD))"
	@tmp=$$(mktemp -d); \
	printf '%s\n' 'int probe(void){return 1;}' > "$$tmp/probe.c"; \
	$(CC) -mcpu=e200z4251n3 -mvle -mhard-float -ffreestanding -c "$$tmp/probe.c" -o "$$tmp/z4.o" || { \
	  printf 'e200 compile test failed (e200z4251n3 VLE hard-float)\n' >&2; rm -rf "$$tmp"; exit 1; }; \
	$(CC) -mcpu=e200z4251n3 -mvle -msoft-float -Wno-missing-multilib -ffreestanding -c "$$tmp/probe.c" -o "$$tmp/z2.o" || { \
	  printf 'e200 compile test failed (soft-float VLE)\n' >&2; rm -rf "$$tmp"; exit 1; }; \
	rm -rf "$$tmp"
	@printf 'toolchain ok\n'

