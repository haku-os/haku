.DEFAULT_GOAL := help

# Colors
RED := \033[0;31m
GREEN := \033[0;32m
YELLOW := \033[0;33m
BLUE := \033[0;34m
CYAN := \033[0;36m
DIM := \033[2m
NC := \033[0m

SHELL := bash

# Modular includes (only targets not yet migrated to robert-flo/haku)
include make/quality.mk
include make/shared-acl.mk

.PHONY: help
help: help-quality help-shared-acl
	@printf "\n$(GREEN) ✓ listo$(NC)\n"
	@printf "\n$(DIM)Los targets de doctor, dev, deploy y tests del sitio ya se migraron a robert-flo/haku.$(NC)\n\n"
