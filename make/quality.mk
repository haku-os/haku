# ═══════════════════════════════════════════════════════════════
# ✅ QUALITY — Tests y verificación local
# ═══════════════════════════════════════════════════════════════
# 🎯 Purpose: Correr los tests del Worker y del runtime, y verificar el build.
#
# 📎 Targets:
#   test                Corre test:worker, test:runtime y test-shared-acl.
#   test-chezmoi-slice  Corre la prueba de chezmoi del slice completo.
#   verify              Compila el sitio y corre los tests.

SHELL := bash

.PHONY: help-quality test test-chezmoi-slice verify

# ═══════════════════════════════════════════════════════════════
# ✅ HELP-QUALITY
# ═══════════════════════════════════════════════════════════════
help-quality: ## Mostrar targets de calidad
	@printf "\n"
	@printf "$(CYAN)✅ Calidad$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  make test                Corré test:worker, test:runtime y test-shared-acl\n"
	@printf "  make test-chezmoi-slice  Corré la prueba de chezmoi del slice completo\n"
	@printf "  make verify              Compilá el sitio y corré los tests\n"

# ═══════════════════════════════════════════════════════════════
# ✅ TEST
# ═══════════════════════════════════════════════════════════════
test: ## Correr test:worker y test:runtime
	@printf "\n$(CYAN)✅ test · worker y runtime$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	npm run test:worker
	npm run test:runtime
	bash scripts/test-shared-acl.sh
	@printf "\n$(GREEN) ✓ tests pasaron$(NC)\n"

test-chezmoi-slice: ## Correr la prueba de chezmoi del slice completo
	@printf "\n$(CYAN)✅ test-chezmoi-slice · chezmoi y dúos$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	bash scripts/test-chezmoi-slice.sh
	@printf "\n$(GREEN) ✓ prueba de chezmoi del slice pasó$(NC)\n"

# ═══════════════════════════════════════════════════════════════
# 🔍 VERIFY
# ═══════════════════════════════════════════════════════════════
verify: ## Compilar el sitio y correr los tests
	@printf "\n$(CYAN)🔍 verify · build y tests$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@$(MAKE) build
	@$(MAKE) test
	@printf "\n$(GREEN) ✓ verificación completa$(NC)\n"
