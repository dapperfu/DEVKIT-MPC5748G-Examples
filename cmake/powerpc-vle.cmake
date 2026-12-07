# Clang for NXP PowerPC e200 (VLE). The examples are freestanding:
# this toolchain does not link EWL or a C library.

set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR powerpc)

if(NOT E200_CLANG)
  if(DEFINED ENV{E200_CLANG})
    set(E200_CLANG "$ENV{E200_CLANG}")
  else()
    set(E200_CLANG "/opt/e200-toolchain/bin/powerpc-unknown-eabi-clang")
  endif()
endif()

if(NOT EXISTS "${E200_CLANG}")
  message(FATAL_ERROR
    "powerpc-unknown-eabi-clang not found at '${E200_CLANG}'. "
    "Set -DE200_CLANG=<path> or the E200_CLANG environment variable.")
endif()

set(CMAKE_C_COMPILER "${E200_CLANG}")
set(CMAKE_ASM_COMPILER "${E200_CLANG}")
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

set(CMAKE_C_FLAGS_INIT "--no-default-config -Wno-missing-multilib")
set(CMAKE_ASM_FLAGS_INIT "--no-default-config -Wno-missing-multilib")
set(CMAKE_EXE_LINKER_FLAGS_INIT "-fuse-ld=lld -nostdlib")

set(CMAKE_USER_MAKE_RULES_OVERRIDE
    "${CMAKE_CURRENT_LIST_DIR}/object-extension.cmake")

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
