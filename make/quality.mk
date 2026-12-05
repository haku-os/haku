# ═══════════════════════════════════════════════════════════════
# ✅ QUALITY — Tests y verificación local
# ═══════════════════════════════════════════════════════════════
# 🎯 Purpose: Correr los tests del Worker y del runtime, y verificar el build.
#
# 📎 Targets:
#   test    Corre test:worker y test:runtime.
#   verify  Compila el sitio y corre los tests.

SHELL := bash

.PHONY: help-quality test verify

# ═══════════════════════════════════════════════════════════════
# ✅ HELP-QUALITY
# ═══════════════════════════════════════════════════════════════
help-quality: ## Mostrar targets de calidad
	@printf "\n"
	@printf "$(CYAN)✅ Calidad$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  make test      Corré test:worker y test:runtime\n"
	@printf "  make verify    Compilá el sitio y corré los tests\n"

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

# ═══════════════════════════════════════════════════════════════
# 🔍 VERIFY
# ═══════════════════════════════════════════════════════════════
verify: ## Compilar el sitio y correr los tests
	@printf "\n$(CYAN)🔍 verify · build y tests$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@$(MAKE) build
	@$(MAKE) test
	@printf "\n$(GREEN) ✓ verificación completa$(NC)\n"
