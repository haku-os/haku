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

# CLI local, se puede sobreescribir: make build DAYBOOK=/ruta/al/binario
DAYBOOK ?= ./.daybook/bin/daybook

# wrangler dev usa 8787 por defecto (wrangler.jsonc no fija puerto).
# El Worker redirige / a /en_US/ y sirve public/ por el binding ASSETS.
DEV_PORT ?= 8787
DEV_PATH ?= /en_US/
SITE_URL ?= http://localhost:$(DEV_PORT)$(DEV_PATH)

# Modular includes
include make/doctor.mk
include make/dev.mk
include make/quality.mk
include make/deploy.mk
include make/shared-acl.mk

.PHONY: help
help: help-doctor help-dev help-quality help-deploy help-shared-acl
	@printf "\n$(GREEN) ✓ listo$(NC)\n"
	@printf "\n$(YELLOW)📋 Acciones rápidas:$(NC)\n"
	@printf "$(DIM)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  De un clone fresco al sitio en el browser:\n"
	@printf "  1. $(BLUE)make doctor$(NC)\n"
	@printf "  2. $(BLUE)make install$(NC)\n"
	@printf "  3. $(BLUE)make og OG_FLAGS=--user-deps$(NC)\n"
	@printf "  4. $(BLUE)make build$(NC)\n"
	@printf "  5. $(BLUE)make dev$(NC)  →  $(CYAN)$(SITE_URL)$(NC)\n"
	@printf "     $(DIM)Worker completo, con stats y likes. O todo el camino de una vez:$(NC) $(BLUE)make up$(NC)\n"
	@printf "  Alternativa sin Worker: $(BLUE)make serve$(NC)  →  $(CYAN)http://localhost:1313$(NC)\n"
	@printf "  Antes de un PR: $(BLUE)make test$(NC)  /  $(BLUE)make verify$(NC)\n\n"
