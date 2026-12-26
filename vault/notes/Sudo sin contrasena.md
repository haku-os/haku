---
date: 2026-12-26
tags: [haku, sudo, workstation-converge]
summary: Configuración permanente e idempotente de sudo sin contraseña para las cuentas de workstation-converge.
---

# Sudo sin contraseña

Configuración permanente e idempotente de `sudo` sin contraseña para las cuentas gestionadas por `workstation-converge` (`haku-os/aur-workstation-converge`).

## Problema que resuelve

1. Evita bloqueos en aprovisionamientos desatendidos, builds en segundo plano y sincronización de dotfiles.
2. Resuelve el bloqueo de `sudo -v` (`verifypw`): si otro archivo en `/etc/sudoers.d/` impone una regla más estricta, `sudo` mantiene `verifypw = all` y exige contraseña salvo que se declare explícitamente `verifypw = any`.

## Regla canónica

Por cada usuario declarado en `--admin-user` y `--users` (nunca cuentas históricas hardcodeadas), `workstation-converge --layer 01` genera y valida con `visudo -cf`:

- `/etc/sudoers.d/00-omarchy-wheel` (precedencia léxica base para `%wheel`)
- `/etc/sudoers.d/04_<usuario>` y `/etc/sudoers.d/zz_04_<usuario>`:

```sudoers
<usuario> ALL=(ALL) NOPASSWD: ALL
Defaults:<usuario> verifypw = any
```

- `/etc/sudoers.d/99_guest-deny` únicamente cuando `guest` está presente en `--disposable-users`.

## Diagnóstico y verificación

```bash
workstation-converge --layer 01 --check --admin-user "$USER" --users "u1 u2"
```

Las reglas se generan dinámicamente en tiempo de ejecución; no se versionan archivos `04_*` ni `zz_04_*` por usuario en el repositorio.
