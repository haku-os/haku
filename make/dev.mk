# ═══════════════════════════════════════════════════════════════
# 🚀 DEV — Build, preview y Worker local
# ═══════════════════════════════════════════════════════════════
# 🎯 Purpose: Compilar el vault, previsualizarlo y levantar el Worker.
#
# 📎 Targets:
#   og       Instala Playwright y Chromium para las tarjetas OG.
#   build    Compila el sitio a public/ con el CLI de Daybook.
#   serve    Sirve la previsualización estática (localhost:1313).
#   dev      Levanta wrangler dev (Worker completo, stats y likes).
#   version  Imprime la versión del CLI.
#   clean    Borra public/.
#   up       doctor → install → og → build → dev (al sitio en el browser).
#
# Variables:
#   DAYBOOK    Binario del CLI (por defecto ./.daybook/bin/daybook)
#   OG_FLAGS   Flags para setup-og, p. ej. --user-deps o --with-deps
#   VERBOSE=1  Pasa --verbose a daybook build
#   ADDR       Pasa --addr a daybook serve, p. ej. 127.0.0.1:1415

SHELL := bash

OG_FLAGS ?=

.PHONY: help-dev og build serve dev version clean up

# ═══════════════════════════════════════════════════════════════
# 🚀 HELP-DEV
# ═══════════════════════════════════════════════════════════════
help-dev: ## Mostrar targets de desarrollo
	@printf "\n"
	@printf "$(CYAN)🚀 Desarrollo$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  make og [OG_FLAGS=--user-deps|--with-deps]  Instalá Playwright y Chromium\n"
	@printf "  make build [VERBOSE=1]                      Compilá el sitio a public/\n"
	@printf "  make serve [ADDR=host:puerto]               Previsualizá en localhost:1313\n"
	@printf "  make dev                                    wrangler dev (stats y likes)\n"
	@printf "  make version                                Versión del CLI de Daybook\n"
	@printf "  make clean                                  Borrá public/\n"
	@printf "  make up                                     Camino completo al Worker local ($(SITE_URL))\n"

# ═══════════════════════════════════════════════════════════════
# 🖼  OG - Playwright y Chromium para las tarjetas sociales
# ═══════════════════════════════════════════════════════════════
og: ## Instalar Playwright y Chromium (OG_FLAGS=--user-deps o --with-deps)
	@printf "\n$(CYAN)🖼  og · instalando Playwright y Chromium$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@if [ ! -x "$(DAYBOOK)" ]; then \
	  printf "  $(RED)✗$(NC) no encuentro el CLI en $(DAYBOOK). Corré $(BLUE)make install$(NC) primero.\n"; \
	  exit 1; \
	fi
	@"$(DAYBOOK)" setup-og $(OG_FLAGS)
	@printf "\n$(GREEN) ✓ runtime de OG listo$(NC)\n"

# ═══════════════════════════════════════════════════════════════
# 🏗  BUILD
# ═══════════════════════════════════════════════════════════════
build: ## Compilar el vault a public/ (VERBOSE=1 para más detalle)
	@printf "\n$(CYAN)🏗  build · compilando el sitio$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@if [ ! -x "$(DAYBOOK)" ]; then \
	  printf "  $(RED)✗$(NC) no encuentro el CLI en $(DAYBOOK). Corré $(BLUE)make install$(NC) primero.\n"; \
	  exit 1; \
	fi
	@"$(DAYBOOK)" build$(if $(filter 1,$(VERBOSE)), --verbose)
	@$(MAKE) --no-print-directory shared-acl-public
	@printf "\n$(GREEN) ✓ sitio compilado en public/$(NC)\n"

# ═══════════════════════════════════════════════════════════════
# 🌐 SERVE
# ═══════════════════════════════════════════════════════════════
serve: ## Previsualizar el sitio estático (ADDR=host:puerto)
	@printf "\n$(CYAN)🌐 serve · previsualización estática$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@if [ ! -x "$(DAYBOOK)" ]; then \
	  printf "  $(RED)✗$(NC) no encuentro el CLI en $(DAYBOOK). Corré $(BLUE)make install$(NC) primero.\n"; \
	  exit 1; \
	fi
	@"$(DAYBOOK)" serve$(if $(ADDR), --addr $(ADDR))

# ═══════════════════════════════════════════════════════════════
# 🚀 DEV - Worker local
# ═══════════════════════════════════════════════════════════════
dev: ## Levantar wrangler dev (Worker completo, stats y likes)
	@printf "\n$(CYAN)🚀 dev · wrangler dev (Worker, stats y likes)$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  Abrí $(CYAN)$(SITE_URL)$(NC)\n\n"
	npm run dev -- --port $(DEV_PORT)

# ═══════════════════════════════════════════════════════════════
# ℹ️  VERSION
# ═══════════════════════════════════════════════════════════════
version: ## Imprimir la versión del CLI de Daybook
	@if [ ! -x "$(DAYBOOK)" ]; then \
	printf "  $(RED)✗$(NC) no encuentro el CLI en $(DAYBOOK). Corré $(BLUE)make install$(NC) primero.\n"; \
	exit 1; \
	fi
	@"$(DAYBOOK)" version

# ═══════════════════════════════════════════════════════════════
# 🧹 CLEAN
# ═══════════════════════════════════════════════════════════════
clean: ## Borrar public/
	@printf "\n$(CYAN)🧹 clean · borrando public/$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	rm -rf public/
	@printf "$(GREEN) ✓ public/ eliminado$(NC)\n"
# ═══════════════════════════════════════════════════════════════
# 🚀 UP - De un clone fresco al Worker local
# ═══════════════════════════════════════════════════════════════
# Corre doctor, install, og, build y dev, en ese orden.
# OG_FLAGS por defecto es --user-deps (solo en up).
# Salta install y og cuando ya están listos de forma verificable.
up: ## doctor → install → og → build → dev
	@printf "\n$(CYAN)🚀 up · del clone al sitio en el browser$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@$(MAKE) doctor
	@set -euo pipefail; \
	NEED_INSTALL=0; \
	if [ ! -x node_modules/.bin/wrangler ]; then NEED_INSTALL=1; fi; \
	if [ ! -x "$(DAYBOOK)" ]; then NEED_INSTALL=1; fi; \
	if [ "$$NEED_INSTALL" -eq 0 ]; then \
	PINNED=$$(tr -d '[:space:]' < .daybook-version 2>/dev/null || true); \
	RAW=$$("$(DAYBOOK)" version 2>/dev/null || true); \
	CURRENT=$$(printf '%s\n' "$$RAW" | awk '{for (i=1;i<=NF;i++) if ($$i ~ /^v?[0-9]/) {print $$i; exit}}'); \
	if [ -z "$$PINNED" ] || [ "$$CURRENT" != "$$PINNED" ]; then NEED_INSTALL=1; fi; \
	fi; \
	if [ "$$NEED_INSTALL" -eq 0 ]; then \
	printf "  $(GREEN)✓$(NC) install ya está listo, lo salto\n"; \
	else \
	$(MAKE) install; \
	fi
	@set -euo pipefail; \
	NEED_OG=1; \
	if [ -x "$(DAYBOOK)" ]; then \
	PW_VER=$$(grep -aoE 'playwright-[0-9]+\.[0-9]+\.[0-9]+' "$(DAYBOOK)" 2>/dev/null | head -n 1 || true); \
	if [ -n "$${XDG_CACHE_HOME:-}" ]; then CACHE="$$XDG_CACHE_HOME"; \
	elif [ "$$(uname -s)" = Darwin ]; then CACHE="$$HOME/Library/Caches"; \
	else CACHE="$$HOME/.cache"; fi; \
	BROWSERS="$${PLAYWRIGHT_BROWSERS_PATH:-$$CACHE/ms-playwright}"; \
	if [ -n "$$PW_VER" ] \
	&& [ -f "$$CACHE/daybook/og/$$PW_VER/node_modules/playwright/package.json" ] \
	&& ls -d "$$BROWSERS"/chromium* >/dev/null 2>&1; then \
	NEED_OG=0; \
	fi; \
	fi; \
	if [ "$$NEED_OG" -eq 0 ]; then \
	printf "  $(GREEN)✓$(NC) Playwright/Chromium ya está listo, salto og\n"; \
	else \
	$(MAKE) og OG_FLAGS="$(if $(OG_FLAGS),$(OG_FLAGS),--user-deps)"; \
	fi
	@$(MAKE) build
	@$(MAKE) dev
