# One core, flash and RAM. The including list sets EXAMPLE, CORE, and REPO_ROOT.
# Flags and sources come from mk/describe.sh, the same place Make uses.

if(NOT TARGET build)
  add_custom_target(build)
endif()

set(DESCRIBE "${REPO_ROOT}/mk/describe.sh")
set(LDSCRIPT_SRC "${REPO_ROOT}/common/linker/core.ld.S")
set(DEVIATIONS "${REPO_ROOT}/common/c-deviations")

function(mpc_words out_var text)
  separate_arguments(_words UNIX_COMMAND "${text}")
  set(${out_var} "${_words}" PARENT_SCOPE)
endfunction()

function(mpc_deviations src out_var)
  set(_extra "")
  if(EXISTS "${DEVIATIONS}")
    file(STRINGS "${DEVIATIONS}" _lines)
    foreach(_line IN LISTS _lines)
      if(_line MATCHES "^#" OR _line STREQUAL "")
        continue()
      endif()
      string(REPLACE "\t" ";" _parts "${_line}")
      list(GET _parts 0 _path)
      list(GET _parts 1 _flags)
      if("${src}" STREQUAL "${REPO_ROOT}/${_path}")
        mpc_words(_flag_list "${_flags}")
        list(APPEND _extra ${_flag_list})
      endif()
    endforeach()
  endif()
  set(${out_var} "${_extra}" PARENT_SCOPE)
endfunction()

function(mpc_add_layout layout)
  execute_process(
    COMMAND "${DESCRIBE}" "${EXAMPLE}" "${CORE}" "${layout}" arch
    OUTPUT_VARIABLE _arch OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY)
  execute_process(
    COMMAND "${DESCRIBE}" "${EXAMPLE}" "${CORE}" "${layout}" cflags
    OUTPUT_VARIABLE _cflags OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY)
  execute_process(
    COMMAND "${DESCRIBE}" "${EXAMPLE}" "${CORE}" "${layout}" asmflags
    OUTPUT_VARIABLE _asmflags OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY)
  execute_process(
    COMMAND "${DESCRIBE}" "${EXAMPLE}" "${CORE}" "${layout}" includes
    OUTPUT_VARIABLE _includes OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY)
  execute_process(
    COMMAND "${DESCRIBE}" "${EXAMPLE}" "${CORE}" "${layout}" lddefs
    OUTPUT_VARIABLE _lddefs OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY)
  execute_process(
    COMMAND "${DESCRIBE}" "${EXAMPLE}" "${CORE}" "${layout}" outdir
    OUTPUT_VARIABLE _outdir OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY)
  execute_process(
    COMMAND "${DESCRIBE}" "${EXAMPLE}" "${CORE}" "${layout}" sources
    OUTPUT_VARIABLE _sources_text OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY)

  mpc_words(_arch_list "${_arch}")
  mpc_words(_cflags_list "${_cflags}")
  mpc_words(_asmflags_list "${_asmflags}")
  mpc_words(_includes_list "${_includes}")
  mpc_words(_lddefs_list "${_lddefs}")
  string(REPLACE "\n" ";" _sources "${_sources_text}")

  set(_tgt "${EXAMPLE}_core${CORE}_${layout}")
  set(_ld "${_outdir}/core.ld")
  file(MAKE_DIRECTORY "${_outdir}")

  add_custom_command(
    OUTPUT "${_ld}"
    COMMAND "${CMAKE_C_COMPILER}" -E -P -x c --no-default-config
            -Wno-missing-multilib ${_lddefs_list}
            -o "${_ld}" "${LDSCRIPT_SRC}"
    DEPENDS "${LDSCRIPT_SRC}" "${DESCRIBE}"
    VERBATIM
  )
  add_custom_target(${_tgt}_ld DEPENDS "${_ld}")

  add_executable(${_tgt} ${_sources})
  add_dependencies(${_tgt} ${_tgt}_ld)
  set_target_properties(${_tgt} PROPERTIES
    EXCLUDE_FROM_ALL TRUE
    LINKER_LANGUAGE C
    OUTPUT_NAME "${EXAMPLE}"
    SUFFIX ".elf"
    RUNTIME_OUTPUT_DIRECTORY "${_outdir}"
  )
  target_compile_options(${_tgt} PRIVATE
    ${_arch_list}
    "$<$<COMPILE_LANGUAGE:C>:${_cflags_list}>"
    "$<$<COMPILE_LANGUAGE:ASM>:${_asmflags_list}>"
    ${_includes_list}
  )
  foreach(_src IN LISTS _sources)
    get_filename_component(_dir "${_src}" DIRECTORY)
    set_property(SOURCE "${_src}" APPEND PROPERTY COMPILE_OPTIONS "-I${_dir}")
    mpc_deviations("${_src}" _dev)
    if(_dev)
      set_property(SOURCE "${_src}" APPEND PROPERTY COMPILE_OPTIONS ${_dev})
    endif()
  endforeach()
  target_link_options(${_tgt} PRIVATE
    ${_arch_list}
    --no-default-config
    -fuse-ld=lld
    -nostdlib
    "LINKER:--gc-sections"
    "LINKER:-T,${_ld}"
  )
  set_property(TARGET ${_tgt} APPEND PROPERTY LINK_DEPENDS "${_ld}")
  add_dependencies(build ${_tgt})
endfunction()

mpc_add_layout(flash)
mpc_add_layout(ram)
