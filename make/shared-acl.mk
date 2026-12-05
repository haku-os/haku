# ═══════════════════════════════════════════════════════════════
# 🔐 SHARED ACL - /z* escribible por el grupo compartido
# ═══════════════════════════════════════════════════════════════
# 🎯 Purpose: que cualquier miembro de wheel pueda operar en /z*.
#
# 📎 Targets:
#   shared-acl         Repara /z* completo (idempotente; necesita sudo).
#   shared-acl-public  Repara solo public/ (idempotente; sin sudo).

SUDO ?= sudo

.PHONY: help-shared-acl shared-acl shared-acl-public

help-shared-acl: ## Mostrar targets de ACL compartidas
	@printf "\n"
	@printf "$(CYAN)🔐 ACL compartidas$(NC)\n"
	@printf "$(CYAN)────────────────────────────────────────────────────────────────────────────────$(NC)\n"
	@printf "  make shared-acl          Reparar /z* (idempotente, sudo)\n"
	@printf "  make shared-acl-public   Reparar public/ (idempotente)\n"

shared-acl: ## Reparar ACLs de /z* (idempotente, requiere sudo)
	@if [ -d /z ]; then \
	  printf "\n$(CYAN)🔐 shared-acl · reparando /z*$(NC)\n"; \
	  $(SUDO) bash scripts/fix-shared-acl.sh; \
	else \
	  printf "  $(DIM)sin /z en esta máquina: nada que reparar$(NC)\n"; \
	fi

shared-acl-public: ## Reparar ACLs de public/ (idempotente)
	@if [ -d public ]; then \
	  bash scripts/fix-shared-acl.sh public; \
	fi
