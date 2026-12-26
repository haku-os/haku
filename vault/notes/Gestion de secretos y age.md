---
date: 2026-12-26
tags: [haku, secretos, age, workstation-converge]
summary: Aprovisionamiento de secretos cifrados con age durante workstation-converge, sin guardar secretos en el paquete.
---

# Gestión de secretos y llaves cifradas (age)

Aprovisionamiento seguro de secretos cifrados con `age` durante `workstation-converge --layer 01` (`haku-os/aur-workstation-converge`).

## Contrato

- El paquete `workstation-converge` **no** almacena secretos ni archivos `.age`.
- El orquestador pasa `--secrets-script <path>` y `--secrets-archive <path>`.
- Si faltan secretos esenciales (`/etc/rclone/rclone.conf` o `~/.ssh/id_ed25519`) en una ejecución real sobre `/` y no se entregó script/archivo, la Capa 01 aborta con error explícito.
- `--unlock-secrets` fuerza el desbloqueo interactivo aunque los archivos ya existan.
