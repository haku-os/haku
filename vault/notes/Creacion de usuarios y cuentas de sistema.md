---
date: 2026-12-26
tags: [haku, usuarios, workstation-converge]
summary: Gestión parametrizada de usuarios con workstation-converge, cuentas sin skel y grupos completos.
---

# Creación de usuarios y cuentas de sistema

Gestión parametrizada de usuarios mediante `workstation-converge --layer 01` y `lib/user-provisioning.sh` (`haku-os/aur-workstation-converge`).

## Principios

- **Zero-skel (ADR 0004):** toda cuenta nueva nace con `useradd -M` y directorio personal vacío `0700`. El contenido de `$HOME` pertenece exclusivamente a `chezmoi` (`haku`).
- **Parametrización explícita:** las cuentas se declaran en `dotfiles/.chezmoidata/workstation.yaml` (`users`, `disposable_users`), nunca hardcodeadas en el motor.
- **Grupos completos:** tanto `--users` como `--admin-user` reciben `wheel,audio,input,video,kvm,storage,render,adbusers` (configurable vía `--req-groups`).
- **Listas para SDDM:** `_resolve_password_hashes` / `_ensure_user_password` solicitan contraseña con TTY (`openssl passwd -6`) o heredan el hash de `--admin-user` en modo `--non-interactive`.
- **Linger activo:** `loginctl enable-linger` se habilita para cada cuenta persistente.

## Diagnóstico

```bash
workstation-converge --layer 01 --check --admin-user "$USER" --users "niri"
id niri
sudo passwd -S niri
```
