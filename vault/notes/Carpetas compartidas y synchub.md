---
date: 2026-12-25
tags: [haku, runbook, shared-dir, synchub, chezmoi]
summary: Contrato único de carpetas compartidas, dúos de shared_dir y synchub, y despliegue con chezmoi en haku.
---

En `haku`, `chezmoi` (con raíz en `dotfiles/`) instala los dos dúos de paquetes de Arch Linux, aplica el contrato único de carpetas compartidas, habilita los watchers y timers del dúo de carpetas, y habilita el montaje de Google Drive una vez creada `/z-drive/cloud`.

## Contrato único de carpetas compartidas

- **Dueño y grupo:** `root:wheel`
- **Modo:** `2770` (setgid, sin acceso para `others`; el modo `2775` no se usa)
- **ACLs:** `g:wheel:rwx`, `m::rwx`, y ACL default `d:g:wheel:rwx`, `d:m::rwx`
- **Excepción de dueño:** `/opt/src` conserva el dueño que compila (`BUILD_USER`, `SUDO_USER` o el usuario que invoca), grupo `wheel`, modo `2770` y las mismas ACLs.
- **Puntos de montaje:** nunca se modifican (si `/z-drive/cloud` ya está montado, se omite).
- **Exclusiones:** en `/z`, `.git` y `.atlas`; en `/z-drive`, `.git`, `.atlas`, `cloud` y `.sync-state`; en las demás raíces, `.git`.

## Dúos instalados por chezmoi

1. **Dúo de carpetas compartidas (`shared_dir` ≥ `v0.3.3`):**
   - Producto: [haku-os/aur-shared_dir](https://github.com/haku-os/aur-shared_dir)
   - Paquete Arch: [haku-os/aur-shared_dir-arch](https://github.com/haku-os/aur-shared_dir-arch) (rama `master`)
   - Instala `/usr/bin/shared_dir`, `/usr/bin/fix_shared_dir_perms.sh`, los watchers `*-perms_watcher.sh` y las unidades `*-perms.service` / `*-perms.timer`.
2. **Dúo de sincronización (`synchub`):**
   - Producto: [haku-os/aur-synchub](https://github.com/haku-os/aur-synchub)
   - Paquete Arch: [haku-os/aur-synchub-arch](https://github.com/haku-os/aur-synchub-arch) (rama `main`)
   - Instala `/usr/bin/synchub`, `/etc/synchub/targets.d/*.conf`, las unidades `synchub@.service`, `synchub@.timer`, `synchub-btrfs-attach.service`, la regla udev `99-almacen-btrfs.rules`, los archivos de `/etc/rclone/`, `/etc/fuse.conf` (`user_allow_other`) y `rclone-gdrive-mount.service`.
   - Al ejecutar `synchub add <nombre>`, la carpeta nueva bajo `/z-drive/<nombre>` se crea con el contrato `root:wheel`, `2770` y ACLs `g:wheel:rwx` + default.

## Orden de ejecución en chezmoi

```mermaid
flowchart LR
  A["dot_config/rclone/symlink_rclone.conf"] --> B["10: Instalar shared_dir v0.3.3 y synchub"]
  B --> C["20: shared_dir --slice --no-monitoring + /etc/skel rclone.conf"]
  C --> D["25: Habilitar y arrancar watchers y timers del dúo"]
  D --> E["30: Verificar /z-drive/cloud y habilitar rclone-gdrive-mount.service"]
```

- `dotfiles/dot_config/rclone/symlink_rclone.conf` deja `~/.config/rclone/rclone.conf` apuntando a `/etc/rclone/rclone.conf`.
- `dotfiles/run_after_10_install-duos.sh` instala o actualiza `shared_dir` a `>= 0.3.3` desde `haku-os/aur-shared_dir-arch` e instala `synchub` desde `haku-os/aur-synchub-arch`.
- `dotfiles/run_after_20_apply-shared-dirs.sh` ejecuta `shared_dir --slice --no-monitoring` (crea y repara las 31 rutas del slice, clona los repos del slice y entrega enlaces, wrappers, variables de Android, `safe.directory` y la papelera XDG) y crea `/etc/skel/.config/rclone/rclone.conf -> /etc/rclone/rclone.conf`.
- `dotfiles/run_after_25_enable-shared-dir-watchers.sh` comprueba que las raíces vigiladas existan y ejecuta `systemctl enable --now` sobre cada `*-perms.service` y `*-perms.timer` del dúo.
- `dotfiles/run_after_30_enable-rclone-mount.sh` comprueba que `/z-drive/cloud` exista antes de ejecutar `systemctl enable --now rclone-gdrive-mount.service`.

## Verificación

```bash
bash scripts/test-chezmoi-slice.sh
bash scripts/test-shared-acl.sh
```
