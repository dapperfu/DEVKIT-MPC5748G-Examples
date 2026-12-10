# Discover firmware examples. A new example is a directory that contains
# a Makefile. This file does not name the examples.

EXAMPLE_DIRS := $(patsubst $(REPO_ROOT)/%/Makefile,%,$(wildcard $(REPO_ROOT)/*/Makefile))
EXAMPLE_NAMES := $(sort $(notdir $(EXAMPLE_DIRS)))

.PHONY: all clean test list format lint $(EXAMPLE_NAMES)
.DEFAULT_GOAL := all

$(EXAMPLE_NAMES):
	+$(MAKE) -C $(REPO_ROOT)/$@

all: $(EXAMPLE_NAMES)

clean:
	rm -rf $(REPO_ROOT)/build

test: all
	$(REPO_ROOT)/make/check-images.sh

list:
	@printf '%s\n' $(EXAMPLE_NAMES)

format:
	$(REPO_ROOT)/make/format.sh

lint:
	$(REPO_ROOT)/make/lint.sh

.PHONY: flash verify
flash verify:
	@printf '%s\n' '$(MAKECMDGOALS) programs one example. Run make -C <example> $(MAKECMDGOALS)' >&2
	@exit 1
