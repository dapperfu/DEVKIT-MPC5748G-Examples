# Build every MPC5748G example. Flash is per example, not from this file.

REPO_ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))

include $(REPO_ROOT)/make/toolchain.mk
include $(REPO_ROOT)/make/subdirs.mk

help:
	@printf '%s\n' \
	  'all              build every example (default)' \
	  'clean            remove build/' \
	  'test             build, then check merged flash images' \
	  'list             print example names' \
	  'check-toolchain  verify the LLVM e200 tools and compile a probe' \
	  'format           check clang-format on files this build adds' \
	  'lint             run cppcheck MISRA on files this build adds' \
	  'help             print this list' \
	  'make -C <example> flash   program that example with opensda' \
	  'V=1              print full tool commands'
