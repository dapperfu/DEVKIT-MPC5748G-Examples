# Build the S32DS MPC5748G examples with third-party/e200_ewl2.
#
# The examples select ewl_c9x_noio, which links libc99, libm and librt
# (and compiler-rt in place of libgcc). Those archives are built from
# third-party/e200_ewl2 for the clang runtime each core uses:
#
#   e200z4-vle    -mcpu=e200z4 -mvle -mhard-float     Z4 cores
#   e200z4-soft   -mcpu=e200z4 -mvle -msoft-float     Z2 cores
#
# Z2 projects are the e200z2 core and turn hardware floating point off.
# This clang has no e200z2, and -mcpu=e200z1 rejects the VLE multi-register
# instructions in the examples. They are compiled -mcpu=e200z4 -msoft-float
# and linked with the e200z1 soft-float EWL archives (same integer ABI)
# plus that core's compiler-rt.
#
#   cmake --preset default
#   cmake --build --preset default -j8

cmake_minimum_required(VERSION 3.21)

if(NOT CMAKE_TOOLCHAIN_FILE)
  set(CMAKE_TOOLCHAIN_FILE "${CMAKE_CURRENT_LIST_DIR}/cmake/powerpc-vle.cmake"
      CACHE FILEPATH "PowerPC VLE clang toolchain")
endif()

project(DEVKIC-MPC5748G-Examples LANGUAGES C ASM)

# Eclipse Debug/Release is selected per example, not by CMAKE_BUILD_TYPE.
foreach(_cfg DEBUG RELEASE RELWITHDEBINFO MINSIZEREL)
  set(CMAKE_C_FLAGS_${_cfg} "")
  set(CMAKE_ASM_FLAGS_${_cfg} "")
  set(CMAKE_EXE_LINKER_FLAGS_${_cfg} "")
endforeach()
set(CMAKE_C_STANDARD_LIBRARIES "")

set(EWL_ROOT "${CMAKE_SOURCE_DIR}/third-party/e200_ewl2")
set(EWL_BUILD_ROOT "${CMAKE_BINARY_DIR}/ewl")
set(EWL_C_INCLUDE "${EWL_ROOT}/EWL_C/include")
set(EWL_PREFIX "${EWL_C_INCLUDE}/lib_c99.prefix")
set(REGNAMES "${CMAKE_SOURCE_DIR}/cmake/powerpc-regnames.h")

# Application flags, the EWL archive directory, and compiler-rt.
# e200z4-soft reuses the e200z1 soft-float archives.
set(VARIANT_CPU_e200z4-vle -mcpu=e200z4 -mvle -mhard-float)
set(VARIANT_CPU_e200z4-soft -mcpu=e200z4 -mvle -msoft-float -mno-spe
    -Wno-missing-multilib)
set(VARIANT_LIB_e200z4-vle "${EWL_BUILD_ROOT}/lib/e200z4-vle")
set(VARIANT_LIB_e200z4-soft "${EWL_BUILD_ROOT}/lib/e200z1-vle")
set(VARIANT_DEP_e200z4-vle ewl-e200z4-vle)
set(VARIANT_DEP_e200z4-soft ewl-e200z1-vle)
set(VARIANT_EWL_e200z4-vle "-mcpu=e200z4;-mvle;-mhard-float")
set(VARIANT_EWL_e200z1-vle "-mcpu=e200z1;-mvle;-msoft-float")
set(VARIANT_RT_e200z4-vle
    "${LLVM_ROOT}/lib/clang-runtimes/e200z4-vle/lib/libclang_rt.builtins.a")
set(VARIANT_RT_e200z4-soft
    "${LLVM_ROOT}/lib/clang-runtimes/e200z1-vle/lib/libclang_rt.builtins.a")

foreach(_rt e200z4-vle e200z4-soft)
  if(NOT EXISTS "${VARIANT_RT_${_rt}}")
    message(FATAL_ERROR
      "compiler-rt builtins not found: ${VARIANT_RT_${_rt}}")
  endif()
endforeach()

function(add_ewl_variant variant)
  set(bdir "${EWL_BUILD_ROOT}/${variant}")
  set(ldir "${EWL_BUILD_ROOT}/lib/${variant}")
  add_custom_target(ewl-${variant}
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_BINARY_DIR}/tmp"
    COMMAND ${CMAKE_COMMAND} -E env "TMPDIR=${CMAKE_BINARY_DIR}/tmp"
            ${CMAKE_COMMAND} -S "${EWL_ROOT}" -B "${bdir}"
              "-DEWL_LLVM_ROOT=${LLVM_ROOT}"
              "-DEWL_TARGET_FLAGS=${VARIANT_EWL_${variant}}"
              "-DEWL_LIB_OUT=${ldir}"
              -G "Unix Makefiles"
    COMMAND ${CMAKE_COMMAND} -E env "TMPDIR=${CMAKE_BINARY_DIR}/tmp"
            ${CMAKE_COMMAND} --build "${bdir}"
              --target ewl_c99 ewl_m ewl_rt
    COMMENT "EWL ${variant} (libc99, libm, librt)"
    USES_TERMINAL
    VERBATIM
  )
endfunction()

add_ewl_variant(e200z4-vle)
add_ewl_variant(e200z1-vle)
add_custom_target(ewl DEPENDS ewl-e200z4-vle ewl-e200z1-vle)

function(add_s32_example)
  cmake_parse_arguments(EX ""
    "TARGET;PROJECT;DIR;CONFIG;VARIANT;OPT"
    "CDEFS;ADEFS;SOURCES;SCRIPTS"
    ${ARGN})
  if(NOT EX_SOURCES)
    message(FATAL_ERROR "${EX_TARGET} has no sources")
  endif()
  if(NOT EX_SCRIPTS)
    message(FATAL_ERROR "${EX_TARGET} has no linker scripts")
  endif()

  set(abs_sources "")
  foreach(_src IN LISTS EX_SOURCES)
    list(APPEND abs_sources "${CMAKE_SOURCE_DIR}/${EX_DIR}/${_src}")
  endforeach()

  add_executable(${EX_TARGET} ${abs_sources})
  set_target_properties(${EX_TARGET} PROPERTIES
    OUTPUT_NAME "${EX_PROJECT}"
    SUFFIX ".elf"
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/examples/${EX_DIR}/${EX_CONFIG}"
    LINKER_LANGUAGE C
  )

  target_compile_definitions(${EX_TARGET} PRIVATE
    __PPC_EABI__=1
    __PPC_VLE__=1
    $<$<COMPILE_LANGUAGE:C>:${EX_CDEFS}>
    $<$<COMPILE_LANGUAGE:ASM>:${EX_ADEFS}>
  )
  target_include_directories(${EX_TARGET} PRIVATE
    "${CMAKE_SOURCE_DIR}/${EX_DIR}/include"
    "${EWL_C_INCLUDE}"
    "${EWL_C_INCLUDE}/pa"
  )
  target_compile_options(${EX_TARGET} PRIVATE
    ${VARIANT_CPU_${EX_VARIANT}}
    -ffunction-sections
    -fdata-sections
    -fsigned-char
    ${EX_OPT}
    -g
    -nostdinc
    --no-default-config
    "$<$<COMPILE_LANGUAGE:C>:-include>"
    "$<$<COMPILE_LANGUAGE:C>:${EWL_PREFIX}>"
    "$<$<COMPILE_LANGUAGE:ASM>:-include>"
    "$<$<COMPILE_LANGUAGE:ASM>:${REGNAMES}>"
  )

  set(_lib "${VARIANT_LIB_${EX_VARIANT}}")
  target_link_options(${EX_TARGET} PRIVATE
    ${VARIANT_CPU_${EX_VARIANT}}
    -nostdlib
    -Wl,--gc-sections
  )
  foreach(_script IN LISTS EX_SCRIPTS)
    target_link_options(${EX_TARGET} PRIVATE
      "-Wl,-T,${CMAKE_SOURCE_DIR}/${EX_DIR}/${_script}")
  endforeach()
  # ewl_c9x_noio.specs: -lc99 -lm -lgcc -lrt. compiler-rt replaces libgcc.
  target_link_libraries(${EX_TARGET} PRIVATE
    -Wl,--start-group
    "${_lib}/libc99.a"
    "${_lib}/libm.a"
    "${VARIANT_RT_${EX_VARIANT}}"
    "${_lib}/librt.a"
    -Wl,--end-group
  )
  set_property(TARGET ${EX_TARGET} PROPERTY LINK_DEPENDS
    "${_lib}/libc99.a" "${_lib}/libm.a" "${_lib}/librt.a")
  add_dependencies(${EX_TARGET} ${VARIANT_DEP_${EX_VARIANT}})
  add_dependencies(examples ${EX_TARGET})
endfunction()

add_custom_target(examples)

execute_process(
  COMMAND python3 "${CMAKE_SOURCE_DIR}/cmake/discover_examples.py"
          --source "${CMAKE_SOURCE_DIR}"
          --output "${CMAKE_BINARY_DIR}/examples.cmake"
  COMMAND_ERROR_IS_FATAL ANY
)
include("${CMAKE_BINARY_DIR}/examples.cmake")
