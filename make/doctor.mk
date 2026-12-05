# ═══════════════════════════════════════════════════════════════
# 🩺 DOCTOR — Diagnóstico del entorno e instalación
# ═══════════════════════════════════════════════════════════════
# 🎯 Purpose: Revisar el entorno de desarrollo e instalar dependencias.
#
# 📎 Targets:
#   doctor   Revisa Node, npm, wrangler, chezmoi y el CLI de Daybook.
#   install  Instala dependencias con npm ci y el CLI fijado en .daybook-version.

SHELL := bash

.PHONY: help-doctor doctor install

# ═══════════════════════════════════════════════════════════════
# 🩺 HELP-DOCTOR
# ═══════════════════════════════════════════════════════════════
help-doctor: ## Mostrar targets de entorno e instalación
	@printf "\n"
	@printf "$(CYAN)🩺 Entorno e instalación$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  make doctor     Revisá Node (>= .nvmrc), npm, wrangler, chezmoi y el CLI\n"
	@printf "  make install    npm ci y el Daybook CLI fijado en .daybook-version\n"

# ═══════════════════════════════════════════════════════════════
# 🩺 DOCTOR
# ═══════════════════════════════════════════════════════════════
doctor: ## Auditar el entorno de desarrollo
	@printf "\n$(CYAN)🩺 doctor · auditando entorno de desarrollo$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@set -euo pipefail; \
	FAIL=0; \
	if [ -f .nvmrc ]; then \
	  REQUIRED=$$(tr -d '[:space:]' < .nvmrc); \
	else \
	REQUIRED=24; \
	fi; \
	if command -v node >/dev/null 2>&1; then \
	NODE_VER=$$(node -v); \
	NODE_MAJOR=$$(echo "$$NODE_VER" | sed 's/^v//' | cut -d. -f1); \
	if [ "$$NODE_MAJOR" -ge "$$REQUIRED" ]; then \
	printf "  $(GREEN)✓$(NC) Node.js: $$NODE_VER $(DIM)(>= $$REQUIRED)$(NC)\n"; \
	else \
	printf "  $(RED)✗$(NC) Node.js: $$NODE_VER $(RED)(se requiere >= $$REQUIRED, según .nvmrc)$(NC)\n"; \
	FAIL=1; \
	fi; \
	else \
	printf "  $(RED)✗$(NC) Node.js: no instalado $(DIM)(se requiere >= $$REQUIRED)$(NC)\n"; \
	FAIL=1; \
	fi; \
	if command -v npm >/dev/null 2>&1; then \
	NPM_VER=$$(npm -v); \
	printf "  $(GREEN)✓$(NC) npm: v$$NPM_VER\n"; \
	else \
	printf "  $(RED)✗$(NC) npm: no instalado$(NC)\n"; \
	FAIL=1; \
	fi; \
	if [ -x node_modules/.bin/wrangler ]; then \
	WRANGLER_VER=$$(node_modules/.bin/wrangler --version 2>/dev/null | head -n 1); \
	printf "  $(GREEN)✓$(NC) wrangler: $$WRANGLER_VER $(DIM)(node_modules/.bin/wrangler)$(NC)\n"; \
	elif command -v wrangler >/dev/null 2>&1; then \
	WRANGLER_VER=$$(wrangler --version 2>/dev/null | head -n 1); \
	printf "  $(GREEN)✓$(NC) wrangler: $$WRANGLER_VER$(NC)\n"; \
	elif command -v npx >/dev/null 2>&1 && npx --no-install wrangler --version >/dev/null 2>&1; then \
	WRANGLER_VER=$$(npx --no-install wrangler --version 2>/dev/null | head -n 1); \
	printf "  $(GREEN)✓$(NC) wrangler: $$WRANGLER_VER $(DIM)(npx)$(NC)\n"; \
	else \
	printf "  $(YELLOW)⚠$(NC) wrangler: no detectado $(DIM)(corré make install)$(NC)\n"; \
	fi; \
	if command -v chezmoi >/dev/null 2>&1; then \
	CHEZMOI_VER=$$(chezmoi --version 2>/dev/null | head -n 1); \
	printf "  $(GREEN)✓$(NC) chezmoi: $$CHEZMOI_VER $(DIM)(opcional)$(NC)\n"; \
	else \
	printf "  $(YELLOW)⚠$(NC) chezmoi: no detectado $(DIM)(opcional, para los dotfiles)$(NC)\n"; \
	fi; \
	PINNED=$$(tr -d '[:space:]' < .daybook-version 2>/dev/null || true); \
	if [ -x "$(DAYBOOK)" ]; then \
	RAW=$$("$(DAYBOOK)" version 2>/dev/null || "$(DAYBOOK)" --version 2>/dev/null || true); \
	CURRENT=$$(printf '%s\n' "$$RAW" | awk '{for (i=1;i<=NF;i++) if ($$i ~ /^v?[0-9]/) {print $$i; exit}}'); \
	if [ -z "$$CURRENT" ]; then CURRENT="$$RAW"; fi; \
	if [ -n "$$PINNED" ] && [ "$$CURRENT" = "$$PINNED" ]; then \
	printf "  $(GREEN)✓$(NC) daybook: $$CURRENT $(DIM)(fijado en .daybook-version)$(NC)\n"; \
	elif [ -n "$$PINNED" ]; then \
	printf "  $(YELLOW)⚠$(NC) daybook: $$CURRENT $(DIM)(se esperaba $$PINNED; corré make install)$(NC)\n"; \
	else \
	printf "  $(GREEN)✓$(NC) daybook: $$CURRENT\n"; \
	fi; \
	else \
	if [ -n "$$PINNED" ]; then \
	printf "  $(YELLOW)⚠$(NC) daybook: no está en $(DAYBOOK) $(DIM)(se esperaba $$PINNED; corré make install)$(NC)\n"; \
	else \
	printf "  $(YELLOW)⚠$(NC) daybook: no está en $(DAYBOOK) $(DIM)(corré make install)$(NC)\n"; \
	fi; \
	fi; \
	if [ "$$FAIL" -ne 0 ]; then \
	printf "\n$(RED) ✗ el entorno no está listo$(NC)\n\n"; \
	exit 1; \
	fi
	@printf "\n$(GREEN) ✓ diagnóstico finalizado$(NC)\n"
	@printf "\n$(YELLOW)📋 Acciones rápidas:$(NC)\n"
	@printf "$(DIM)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  • instalar dependencias y el CLI: $(BLUE)make install$(NC)\n\n"

# ═══════════════════════════════════════════════════════════════
# 📦 INSTALL
# ═══════════════════════════════════════════════════════════════
install: ## Instalar dependencias npm y el CLI de Daybook
	@printf "\n$(CYAN)📦 install · instalando dependencias y el CLI$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	npm ci
	npm run daybook:setup
	@printf "\n$(GREEN) ✓ dependencias y CLI instalados$(NC)\n"
