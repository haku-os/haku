# ═══════════════════════════════════════════════════════════════
# ✅ QUALITY — Tests aún no migrados a robert-flo/haku
# ═══════════════════════════════════════════════════════════════
# 🎯 Purpose: Conservar solo las pruebas pendientes de migrar.
#
# 📎 Targets:
#   test-shared-acl     Corre bash scripts/test-shared-acl.sh.
#   test-chezmoi-slice  Corre la prueba de chezmoi del slice completo.

SHELL := bash

.PHONY: help-quality test-shared-acl test-chezmoi-slice

# ═══════════════════════════════════════════════════════════════
# ✅ HELP-QUALITY
# ═══════════════════════════════════════════════════════════════
help-quality: ## Mostrar targets de calidad pendientes
	@printf "\n"
	@printf "$(CYAN)✅ Calidad (pendiente de migrar)$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  make test-shared-acl     Corré bash scripts/test-shared-acl.sh\n"
	@printf "  make test-chezmoi-slice  Corré la prueba de chezmoi del slice completo\n"

# ═══════════════════════════════════════════════════════════════
# ✅ TEST-SHARED-ACL
# ═══════════════════════════════════════════════════════════════
test-shared-acl: ## Correr la prueba de ACL compartidas
	@printf "\n$(CYAN)✅ test-shared-acl · ACL compartidas$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	bash scripts/test-shared-acl.sh
	@printf "\n$(GREEN) ✓ prueba de ACL compartidas pasó$(NC)\n"

# ═══════════════════════════════════════════════════════════════
# ✅ TEST-CHEZMOI-SLICE
# ═══════════════════════════════════════════════════════════════
test-chezmoi-slice: ## Correr la prueba de chezmoi del slice completo
	@printf "\n$(CYAN)✅ test-chezmoi-slice · chezmoi y dúos$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	bash scripts/test-chezmoi-slice.sh
	@printf "\n$(GREEN) ✓ prueba de chezmoi del slice pasó$(NC)\n"
