# Read one field from make/cores.txt.
# $(call map_val,field,core)

MAP_FILE := $(REPO_ROOT)/make/cores.txt

map_val = $(shell awk -v ex='$(EXAMPLE)' -v co='$(2)' -v key='$(1)' '\
function val(k,    i, a) { \
  for (i = 1; i <= NF; i++) { split($$i, a, "="); if (a[1] == k) return a[2]; } \
} \
substr($$0,1,1) != "#" && val("example") == ex && val("core") == co { print val(key); exit }' \
$(MAP_FILE))
