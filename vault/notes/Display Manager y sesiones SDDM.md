---
date: 2026-12-26
tags: [haku, sddm, rice, workstation-converge]
summary: Configuración del greeter SDDM con tema Rice, gestionada por workstation-converge.
---

# Display Manager y sesiones SDDM (Rice)

Configuración del greeter SDDM (tema Rice) gestionada por `workstation-converge --layer 01` (`haku-os/aur-workstation-converge`).

## Qué aplica

- Desactiva `autologin.conf` moviéndolo a `/etc/sddm.conf.d-disabled/`.
- Instala `10-theme.conf`, `10-wayland.conf`, `99-omarchy-login.conf`, `greeter.conf`, `theme.conf` en `/etc/sddm.conf.d/`.
- Instala `/usr/share/sddm/hyprland.lua`, `/usr/local/bin/sddm-rice-sync` y `/etc/sudoers.d/sddm-rice`.
- Sincroniza el tema Rice en `/usr/share/sddm/themes/rice/` y enlaza las fuentes `MapleMono-{Regular,Light,Medium}.ttf`.
- Soporta `--sddm-wallpaper <ruta>` (declarable en `workstation.yaml`) para fijar una imagen portable en `background.jpg`.

## Activación

`greetd` queda deshabilitado y `sddm.service` habilitado como Display Manager por defecto (Capa 04).
