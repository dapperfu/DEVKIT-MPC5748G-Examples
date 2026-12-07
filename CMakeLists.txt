# Build every MPC5748G example for all three cores and merge the images.
# Freestanding clang. The compiler flags live in mk/describe.sh.

cmake_minimum_required(VERSION 3.21)

if(NOT CMAKE_TOOLCHAIN_FILE)
  set(CMAKE_TOOLCHAIN_FILE "${CMAKE_CURRENT_LIST_DIR}/cmake/powerpc-vle.cmake"
      CACHE FILEPATH "PowerPC VLE clang toolchain")
endif()

project(DEVKIC-MPC5748G-Examples LANGUAGES C ASM)

foreach(_cfg DEBUG RELEASE RELWITHDEBINFO MINSIZEREL)
  set(CMAKE_C_FLAGS_${_cfg} "")
  set(CMAKE_ASM_FLAGS_${_cfg} "")
  set(CMAKE_EXE_LINKER_FLAGS_${_cfg} "")
endforeach()
set(CMAKE_C_STANDARD_LIBRARIES "")

add_custom_target(build)

include("${CMAKE_CURRENT_LIST_DIR}/cmake/cores.cmake")

add_custom_target(test
  COMMAND "${CMAKE_SOURCE_DIR}/mk/check-images.sh"
  DEPENDS build
  USES_TERMINAL
)
add_custom_target(run
  COMMAND "${CMAKE_SOURCE_DIR}/mk/run.sh"
  DEPENDS build
  USES_TERMINAL
)
add_custom_target(format
  COMMAND "${CMAKE_SOURCE_DIR}/mk/format.sh"
  USES_TERMINAL
)
add_custom_target(lint
  COMMAND "${CMAKE_SOURCE_DIR}/mk/lint.sh"
  USES_TERMINAL
)
