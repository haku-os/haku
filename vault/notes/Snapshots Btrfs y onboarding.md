---
date: 2026-12-26
tags: [haku, btrfs, snapshots, onboarding]
summary: Referencia de snapshots Btrfs, política de dúos Arch y onboarding de máquinas padre e hija.
---

# Snapshots Btrfs y política de repositorios Arch

Referencia rápida consolidada al migrar Capa 01 a `haku`:

- **Snapshots Btrfs:** la estación usa subvolúmenes Btrfs para recuperación y rollback del perfil desechable `sandbox` (`sandbox-btrfs-boot-reset.service`).
- **Política de repositorios Arch (dúos):** todo código ejecutable vive en `haku-os/aur-<nombre>` y su empaquetado en `haku-os/aur-<nombre>-arch` con `_commit` fijado, `sha256sums` verificado y `.SRCINFO` generado en CI. Ver [[Estandar de duo de repositorios]].
- **Onboarding PADRE vs. HIJA:** `onboard-machine.sh` realiza el bootstrap base (`gh`, `[omarchy-personal]`, `/z`, rol) y con `--full` delega la convergencia de capas en `workstation-converge`.
