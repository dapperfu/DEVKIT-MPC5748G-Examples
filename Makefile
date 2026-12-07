# Build every MPC5748G example for all three cores, then merge.

REPO_ROOT := ${abspath ${dir ${lastword ${MAKEFILE_LIST}}}}

.DEFAULT_GOAL := build

.PHONY: clean run test format lint help

include ${REPO_ROOT}/mk/examples.mk

clean:
	rm -rf ${REPO_ROOT}/build

run: build
	${REPO_ROOT}/mk/run.sh

test: build
	${REPO_ROOT}/mk/check-images.sh

format:
	${REPO_ROOT}/mk/format.sh

lint:
	${REPO_ROOT}/mk/lint.sh

help:
	@printf '%s\n' \
	  'build    compile every core and merge S-record and HEX images' \
	  'clean    remove build/' \
	  'run      build, then flash when MPC5748G_FLASH_CMD is set' \
	  'test     check each merged flash image for every core' \
	  'format   check clang-format on files this build adds' \
	  'lint     run cppcheck MISRA on files this build adds' \
	  'help     print this list'
