---
date: 2026-12-26
tags: [haku, guest, sandbox, usuarios]
summary: Aprovisionamiento de cuentas volátiles guest y sandbox con UIDs reservados fuera del rango secuencial.
---

# Usuarios amnésicos y desechables (guest y sandbox)

Aprovisionamiento de cuentas volátiles con UIDs reservados fuera del rango secuencial `1000+` mediante `workstation-converge --layer 01 --disposable-users "guest sandbox"`.

## UIDs y migración

- `guest`: **UID `1500`** (`user-1500.slice`, `user@1500.service.d/cleanup.conf`, `/etc/sudoers.d/99_guest-deny`).
- `sandbox`: **UID `1501`** (`user-1501.slice`, `user@1501.service.d/rollback.conf`, `sandbox-btrfs-boot-reset.service`).
- Si existen unidades heredadas de `1007`/`1008`, `step_01_amnesic_users` las retira y migra las cuentas existentes a `1500`/`1501`.
- Instala `/etc/pam.d/{su,system-login}`, `/etc/ufw/before.rules` (y recarga `ufw` si está activo), `/etc/polkit-1/rules.d/00-guest-block.rules`, `/etc/amnesic-skel` y los managers en `/usr/local/bin/`.
