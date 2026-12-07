# Build one core, flash and RAM. The including Makefile sets EXAMPLE, CORE,
# and REPO_ROOT. Recipes come from mk/describe.sh so Make and CMake share them.

ifeq (${origin CC},default)
CC := /opt/e200-toolchain/bin/powerpc-unknown-eabi-clang
endif
export CC

DESCRIBE := ${REPO_ROOT}/mk/describe.sh
LDSCRIPT_SRC := ${REPO_ROOT}/common/linker/core.ld.S
DEVIATIONS := ${REPO_ROOT}/common/c-deviations

ARCH := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} flash arch}
CFLAGS := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} flash cflags}
RAM_CFLAGS := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} ram cflags}
ASMFLAGS := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} flash asmflags}
RAM_ASMFLAGS := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} ram asmflags}
INCLUDES := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} flash includes}
FLASH_LDDEFS := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} flash lddefs}
RAM_LDDEFS := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} ram lddefs}
FLASH_SOURCES := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} flash sources}
RAM_SOURCES := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} ram sources}
FLASH_DIR := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} flash outdir}
RAM_DIR := ${shell ${DESCRIBE} ${EXAMPLE} ${CORE} ram outdir}

FLASH_ELF := ${FLASH_DIR}/${EXAMPLE}.elf
RAM_ELF := ${RAM_DIR}/${EXAMPLE}.elf
FLASH_LD := ${FLASH_DIR}/core.ld
RAM_LD := ${RAM_DIR}/core.ld

objname = ${1}/obj/${subst /,__,${patsubst ${REPO_ROOT}/%,%,${2}}}.o

FLASH_OBJS := ${foreach src,${FLASH_SOURCES},${call objname,${FLASH_DIR},${src}}}
RAM_OBJS := ${foreach src,${RAM_SOURCES},${call objname,${RAM_DIR},${src}}}

.PHONY: all flash ram
all: ${FLASH_ELF} ${RAM_ELF}
flash: ${FLASH_ELF}
ram: ${RAM_ELF}

${FLASH_LD}: ${LDSCRIPT_SRC} ${DESCRIBE}
	mkdir -p ${dir ${@}}
	${CC} -E -P -x c --no-default-config -Wno-missing-multilib ${FLASH_LDDEFS} -o ${@} ${LDSCRIPT_SRC}

${RAM_LD}: ${LDSCRIPT_SRC} ${DESCRIBE}
	mkdir -p ${dir ${@}}
	${CC} -E -P -x c --no-default-config -Wno-missing-multilib ${RAM_LDDEFS} -o ${@} ${LDSCRIPT_SRC}

define compile_one
${call objname,${1},${3}}: ${3} ${DEVIATIONS} ${DESCRIBE} ${REPO_ROOT}/mk/compile-one.sh
	${REPO_ROOT}/mk/compile-one.sh "${call objname,${1},${3}}" "${3}" "${EXAMPLE}" "${CORE}"
endef

${foreach src,${FLASH_SOURCES},${eval ${call compile_one,${FLASH_DIR},flash,${src}}}}
${foreach src,${RAM_SOURCES},${eval ${call compile_one,${RAM_DIR},ram,${src}}}}

${FLASH_ELF}: ${FLASH_OBJS} ${FLASH_LD}
	mkdir -p ${dir ${@}}
	${CC} ${ARCH} --no-default-config -fuse-ld=lld -nostdlib -Wl,--gc-sections -Wl,-T,${FLASH_LD} ${FLASH_OBJS} -o ${@}

${RAM_ELF}: ${RAM_OBJS} ${RAM_LD}
	mkdir -p ${dir ${@}}
	${CC} ${ARCH} --no-default-config -fuse-ld=lld -nostdlib -Wl,--gc-sections -Wl,-T,${RAM_LD} ${RAM_OBJS} -o ${@}
