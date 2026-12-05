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

# Modular includes
include make/doctor.mk
include make/dev.mk
include make/quality.mk
include make/deploy.mk

.PHONY: help
help: help-doctor help-dev help-quality help-deploy
	@printf "\n$(GREEN) ✓ listo$(NC)\n"
	@printf "\n$(YELLOW)📋 Acciones rápidas:$(NC)\n"
	@printf "$(DIM)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf " • diagnosticar entorno: $(BLUE)make doctor$(NC)\n"
	@printf " • instalar dependencias y el CLI: $(BLUE)make install$(NC)\n"
	@printf " • instalar Playwright/Chromium: $(BLUE)make og OG_FLAGS=--user-deps$(NC)\n"
	@printf " • compilar el sitio: $(BLUE)make build$(NC)\n"
	@printf " • previsualizar estático: $(BLUE)make serve$(NC)\n"
	@printf " • Worker local (stats y likes): $(BLUE)make dev$(NC)\n"
	@printf " • tests: $(BLUE)make test$(NC)\n"
	@printf " • verificación completa: $(BLUE)make verify$(NC)\n\n"
