# Program one flash-resident HEX image with the installed opensda CLI.
# https://github.com/dapperfu/opensda
# The current OpenSDA server erases the whole MPC flash module on vFlashDone,
# so unrelated applications in that module are not preserved.

OPENSDA ?= opensda
OPENSDA_DEVICE ?= $(DEVICE)

define opensda_require
	if ! command -v $(OPENSDA) >/dev/null 2>&1; then \
	  printf 'Missing opensda.\n' >&2; \
	  printf 'Put the opensda binary on PATH (https://github.com/dapperfu/opensda).\n' >&2; \
	  exit 1; \
	fi
endef

.PHONY: flash verify
flash: $(FLASH_IMAGE)
	@$(opensda_require)
	$(OPENSDA) flash --verify -d $(OPENSDA_DEVICE) $(FLASH_IMAGE)

verify: $(FLASH_IMAGE)
	@$(opensda_require)
	$(OPENSDA) verify -d $(OPENSDA_DEVICE) $(FLASH_IMAGE)
