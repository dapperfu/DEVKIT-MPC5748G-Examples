# CMake's Generic platform names objects <file>.<ext>.obj.
# These archives and examples use <file>.o.

foreach(_lang C CXX ASM)
  set(CMAKE_${_lang}_OUTPUT_EXTENSION ".o")
  set(CMAKE_${_lang}_OUTPUT_EXTENSION_REPLACE 1)
endforeach()
unset(_lang)
