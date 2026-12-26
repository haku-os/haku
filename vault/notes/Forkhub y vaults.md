---
title: "Forkhub y vaults"
tags:
  - forkhub
  - vaults
  - duo-repo
  - slice-8
date: 2026-12-26
---

# Forkhub y vaults

`forkhub` es el CLI y temporizador de sistema (`forkhub.timer`) que audita y sincroniza la flota declarativa de forks y repositorios en `/etc/forkhub/repos.d/*.conf`.

## Dúo canónico y responsabilidad

| Rol | Repo |
| --- | --- |
| Código, tests y `repos.d/` | `haku-os/aur-forkhub` |
| Empaquetado Arch | `haku-os/aur-forkhub-arch` |
| Orquestación en `haku` | `dotfiles/.chezmoidata/duos.yaml` + `dotfiles/.chezmoiscripts/07-timers/run_onchange_after_45-enable-forkhub-timer.sh.tmpl` |

- **Lo que sí hace:** audita la topología (`forkhub audit`), consulta upstreams (`forkhub upstream`), sincroniza forks (`sync-upstream` según ADR 0024 / ADR 013) y actualiza clones locales (`forkhub update`).
- **Lo que no hace:** no crea `/zt/.tmp` ni ejecuta `chmod -R g+rwX` en `/z/*`; los permisos y ACLs multiusuario pertenecen exclusivamente a `shared_dir`.
- **Temporizador:** `forkhub.timer` es una unidad de **sistema** (diario `04:30`, `RandomizedDelaySec=1800`, `Persistent=true`).

## Vaults en `/z/vaults/`

Los vaults de Obsidian compartidos viven en `/z/vaults/` (auditable con `forkhub audit`):

- `kaku-vault` (`rf-2027/kaku-vault`)
- `pj-domina-rf-vault` (`rf-2027/pj-domina-rf-vault`)
- `PJ-EXPO-rf-vault` (`rf-2027/PJ-EXPO-rf-vault`)
- `PJ-NIRI-rf-omarchy-workstation` (`rf-2027/PJ-NIRI-rf-omarchy-workstation`)

> El directorio vacío heredado `/z/PJ-NIRI-rf-omarchy-workstation` se retiró al consolidar el clon dentro de `/z/vaults/PJ-NIRI-rf-omarchy-workstation`.
