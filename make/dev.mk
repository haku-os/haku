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
#
# Variables:
#   DAYBOOK    Binario del CLI (por defecto ./.daybook/bin/daybook)
#   OG_FLAGS   Flags para setup-og, p. ej. --user-deps o --with-deps
#   VERBOSE=1  Pasa --verbose a daybook build
#   ADDR       Pasa --addr a daybook serve, p. ej. 127.0.0.1:1415

SHELL := bash

OG_FLAGS ?=

.PHONY: help-dev og build serve dev version clean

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
	npm run dev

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
