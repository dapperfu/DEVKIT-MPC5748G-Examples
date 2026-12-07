# Clang for NXP PowerPC e200 (VLE). The C library is third-party/e200_ewl2,
# not the toolchain, so compiler checks must not try to link.

set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR powerpc)

if(NOT LLVM_ROOT)
  if(DEFINED ENV{POWERPC_VLE_LLVM})
    set(LLVM_ROOT "$ENV{POWERPC_VLE_LLVM}")
  elseif(EXISTS "/opt/e200-toolchain/lib/llvm/bin/clang")
    set(LLVM_ROOT "/opt/e200-toolchain/lib/llvm")
  else()
    set(LLVM_ROOT "/opt/nxp/powerpc-vle-llvm")
  endif()
endif()
set(LLVM_ROOT "${LLVM_ROOT}" CACHE PATH
    "Root of the PowerPC VLE LLVM toolchain (the directory that contains bin/clang)")

if(NOT EXISTS "${LLVM_ROOT}/bin/clang")
  message(FATAL_ERROR
    "No clang found under LLVM_ROOT='${LLVM_ROOT}'. "
    "Set -DLLVM_ROOT=<dir> or the POWERPC_VLE_LLVM environment variable.")
endif()

set(CMAKE_C_COMPILER   "${LLVM_ROOT}/bin/clang")
set(CMAKE_ASM_COMPILER "${LLVM_ROOT}/bin/clang")
set(CMAKE_C_COMPILER_TARGET powerpc-unknown-eabi)
set(CMAKE_ASM_COMPILER_TARGET powerpc-unknown-eabi)
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# An installed toolchain configuration file would point at its own copy of
# EWL. This build selects headers and libraries itself.
set(CMAKE_C_FLAGS_INIT "--no-default-config")
set(CMAKE_ASM_FLAGS_INIT "--no-default-config")

set(CMAKE_USER_MAKE_RULES_OVERRIDE
    "${CMAKE_CURRENT_LIST_DIR}/object-extension.cmake")

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
