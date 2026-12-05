# ═══════════════════════════════════════════════════════════════
# 🚢 DEPLOY — Migraciones y publicación (producción)
# ═══════════════════════════════════════════════════════════════
# 🎯 Purpose: Aplicar migraciones D1 remotas y desplegar el Worker.
#    Ambos targets tocan producción y exigen CONFIRM=1.
#
# 📎 Targets:
#   migrate  wrangler d1 migrations apply DB --remote (D1 de producción)
#   deploy   migrate + wrangler deploy (Worker en vivo)

SHELL := bash

.PHONY: help-deploy migrate deploy

# ═══════════════════════════════════════════════════════════════
# 🚢 HELP-DEPLOY
# ═══════════════════════════════════════════════════════════════
help-deploy: ## Mostrar targets de publicación
	@printf "\n"
	@printf "$(CYAN)🚢 Publicación (producción)$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  make migrate CONFIRM=1  Aplicá migraciones al D1 remoto de producción\n"
	@printf "  make deploy CONFIRM=1   Migraciones remotas y despliegue del Worker\n"

define confirm-prod
	if [ "$(CONFIRM)" != "1" ]; then \
	printf "\n$(RED)✗ se detuvo: este comando toca producción.$(NC)\n"; \
	printf "  $(1)\n"; \
	printf "  Para seguir, corré: $(BLUE)make $(2) CONFIRM=1$(NC)\n\n"; \
	exit 1; \
	fi
endef

# ═══════════════════════════════════════════════════════════════
# 🗄  MIGRATE
# ═══════════════════════════════════════════════════════════════
migrate: ## Aplicar migraciones al D1 remoto (exige CONFIRM=1)
	@printf "\n$(CYAN)🗄  migrate · D1 remoto de producción$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@$(call confirm-prod,db:migrate corre «wrangler d1 migrations apply DB --remote» y escribe en la base de producción.,migrate)
	npm run db:migrate
	@printf "\n$(GREEN) ✓ migraciones aplicadas$(NC)\n"

# ═══════════════════════════════════════════════════════════════
# 🚢 DEPLOY
# ═══════════════════════════════════════════════════════════════
deploy: ## Migrar D1 remoto y desplegar el Worker (exige CONFIRM=1)
	@printf "\n$(CYAN)🚢 deploy · Worker y D1 de producción$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@$(call confirm-prod,deploy corre las migraciones remotas y publica el Worker en vivo.,deploy)
	npm run deploy
	@printf "\n$(GREEN) ✓ desplegado$(NC)\n"
