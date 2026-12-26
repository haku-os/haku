---
date: 2026-12-26
tags: [haku, wallpapers, workstation-converge]
summary: Gestión de fondos compartidos en /z/wallpaper-collection y fondos globales en /usr/share/backgrounds.
---

# Repositorio de wallpapers y medios

Gestión centralizada de fondos compartidos en `/z/wallpaper-collection` y fondos globales en `/usr/share/backgrounds/` vía `workstation-converge --layer 02` (`haku-os/aur-workstation-converge`).

## Separación de responsabilidades

| Recurso | Dueño |
| --- | --- |
| Directorios `/z*`, ACLs y watchers | `shared_dir` (`haku-os/aur-shared_dir`) |
| Sincronización `rclone`/Btrfs | `synchub` (`haku-os/aur-synchub`) |
| Clon/update de `wallpaper-collection` y fondos globales | `workstation-converge --layer 02` |
| Parámetros (`wallpapers_dir`, `wallpapers_repo`, `background_urls`) | `dotfiles/.chezmoidata/workstation.yaml` |

## Diagnóstico

```bash
workstation-converge --layer 02 --check \
  --wallpapers-dir /z/wallpaper-collection \
  --wallpapers-repo https://github.com/robert-flo/wallpaper-collection.git
```
