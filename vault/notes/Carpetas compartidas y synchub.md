---
date: 2026-12-26
tags: [haku, runbook, shared-dir, synchub, chezmoi, btrfs-gfs, udev]
summary: Runbook canónico de carpetas compartidas y suite declarativa synchub (contrato único, dúos Arch, retención GFS, automatización udev y despliegue con chezmoi en haku).
---

En `haku`, `chezmoi` (con raíz en `dotfiles/`) instala los dos dúos de paquetes de Arch Linux, aplica el contrato único de carpetas compartidas, habilita los watchers y timers del dúo de carpetas, y habilita el montaje de Google Drive una vez creada `/z-drive/cloud`.

## Contrato único de carpetas compartidas

- **Dueño y grupo:** `root:wheel`
- **Modo:** `2770` (setgid, sin acceso para `others`; el modo `2775` no se usa)
- **ACLs:** `g:wheel:rwx`, `m::rwx`, y ACL default `d:g:wheel:rwx`, `d:m::rwx`
- **Excepción de dueño:** `/opt/src` conserva el dueño que compila (`BUILD_USER`, `SUDO_USER` o el usuario que invoca), grupo `wheel`, modo `2770` y las mismas ACLs.
- **Puntos de montaje:** nunca se modifican (si `/z-drive/cloud` ya está montado, se omite).
- **Exclusiones:** en `/z`, `.git` y `.atlas`; en `/z-drive`, `.git`, `.atlas`, `cloud` y `.sync-state`; en las demás raíces, `.git`.
- **Papelera XDG:** el dúo crea `<raíz>/.Trash` (`3770` + ACLs) y las papeleras freedesktop por usuario `<punto-de-montaje>/.Trash-<uid>/{files,info}` (`0700`, dueño del usuario) para todos los miembros de `wheel`.

## Dúos instalados por chezmoi

1. **Dúo de carpetas compartidas (`shared_dir` ≥ `0.3.4`):**
   - Producto: [haku-os/aur-shared_dir](https://github.com/haku-os/aur-shared_dir)
   - Paquete Arch: [haku-os/aur-shared_dir-arch](https://github.com/haku-os/aur-shared_dir-arch) (rama `master`)
   - Instala `/usr/bin/shared_dir`, `/usr/bin/fix_shared_dir_perms.sh`, los watchers `*-perms_watcher.sh` y las unidades `*-perms.service` / `*-perms.timer`.
   - Es el único creador y reparador de las 31 carpetas del slice, hace los clones del slice sin pisar clones existentes, y entrega enlaces (con propiedad de cada usuario en `$HOME` y en `/etc/skel`), wrappers de Neovim, variables de Android, `safe.directory` y papelera XDG.
2. **Dúo de sincronización (`synchub` ≥ `0.1.0-2`):**
   - Producto: [haku-os/aur-synchub](https://github.com/haku-os/aur-synchub)
   - Paquete Arch: [haku-os/aur-synchub-arch](https://github.com/haku-os/aur-synchub-arch) (rama `main`)
   - Instala `/usr/bin/synchub`, `/etc/synchub/targets.d/*.conf`, `/usr/lib/systemd/system/synchub@{.service,.timer}`, `/usr/lib/systemd/system/synchub-btrfs-attach.service`, `/usr/lib/udev/rules.d/99-almacen-btrfs.rules`, `/etc/rclone/{exclusiones-sync.txt,sync-idalia.conf,sync-uploads-gracie.conf}`, `/etc/environment.d/20-rclone.conf`, `/etc/profile.d/20-rclone.sh`, `/etc/fish/conf.d/rclone.fish`, `/etc/fuse.conf` (`user_allow_other`) y `/usr/lib/systemd/system/rclone-gdrive-mount.service`.
   - Instalar el paquete no habilita unidades. Al ejecutar `synchub add <nombre>`, la carpeta nueva bajo `/z-drive/<nombre>` se crea con el contrato `root:wheel`, `2770` y ACLs `g:wheel:rwx` + default, y **no** crea enlaces en `/home/*` ni en `/etc/skel` (esos enlaces son responsabilidad exclusiva de `haku-os/aur-shared_dir`).

## Orden de ejecución en chezmoi

```mermaid
flowchart LR
  A["dot_config/rclone/symlink_rclone.conf"] --> B["10: Instalar shared_dir >= 0.3.4 y synchub >= 0.1.0-2"]
  B --> C["20: shared_dir --slice --no-monitoring + /etc/skel rclone.conf"]
  C --> D["25: Habilitar y arrancar watchers y timers del dúo"]
  D --> E["30: Verificar /z-drive/cloud y habilitar/arrancar rclone-gdrive-mount.service"]
```

- `dotfiles/dot_config/rclone/symlink_rclone.conf` deja `~/.config/rclone/rclone.conf` apuntando a `/etc/rclone/rclone.conf`.
- `dotfiles/run_after_10_install-duos.sh` instala o actualiza `shared_dir` (`>= 0.3.4`) desde `haku-os/aur-shared_dir-arch` y `synchub` (`>= 0.1.0-2`) desde `haku-os/aur-synchub-arch`.
- `dotfiles/run_after_20_apply-shared-dirs.sh` ejecuta `shared_dir --slice --no-monitoring` y crea `/etc/skel/.config/rclone/rclone.conf -> /etc/rclone/rclone.conf`.
- `dotfiles/run_after_25_enable-shared-dir-watchers.sh` comprueba que las 6 raíces vigiladas existan y ejecuta `systemctl enable --now` sobre cada `*-perms.service` y `*-perms.timer`.
- `dotfiles/run_after_30_enable-rclone-mount.sh` comprueba que `/z-drive/cloud` exista; si `/etc/rclone/rclone.conf` define `[gdrive]` ejecuta `systemctl enable --now rclone-gdrive-mount.service`, y en máquinas limpias sin `[gdrive]` habilita la unidad sin arrancarla hasta configurar el remoto.

---

## Suite declarativa `synchub`, retención GFS y automatización udev

`synchub` consolida la sincronización multiusuario en un motor declarativo gobernado por archivos de configuración en `/etc/synchub/targets.d/*.conf` y plantillas parametrizadas de systemd (`synchub@.service` y `synchub@.timer`).

### Configuración declarativa (`targets.d/`)

Cada objetivo vive en `/etc/synchub/targets.d/<nombre>.conf`:

```ini
name="tries"
description="Entorno de Código y Proyectos"
local_path="/z-drive/tries"
cloud_remote="gdrive:gracie"
local_btrfs_dest="gracie"
role="master"
interval="30min"
boot_delay="5min"
enable_watcher=true
watcher_debounce=300
enable_shield=false
empty_folder_shield=true
enable_btrfs_snapshots=true
btrfs_retention_policy="gfs"
cloud_trash=true
skip_symlinks=true
```

`synchub` invoca `rclone` con `--skip-links` para evitar ciclos de enlaces simbólicos contra la nube.

| Objetivo | Definición | Origen local | Destino remoto | Características clave |
| --- | --- | --- | --- | --- |
| **`tries`** | `tries.conf` | `/z-drive/tries` | `gdrive:gracie` + Btrfs | Snapshots CoW GFS, watcher continuo, delta guard. |
| **`idalia`** | `idalia.conf` | `/z-drive/idalia` | `gdrive:Idalia` | Topología master/replica, empty-folder shield. |
| **`uploads-gracie`** | `uploads-gracie.conf` | `/z-drive/uploads-gracie` | `gdrive:Uploads-Gracie` | Transferencias y subidas continuas. |
| **`boveda`** | `boveda.conf` | `/z-drive/boveda` | `gdrive_boveda:` | Cifrado transparente AES-256 vía Rclone Crypt. |

### CLI maestro `/usr/bin/synchub`

```bash
# Estado global unificado
synchub status

# Sincronizar un objetivo o todos
synchub sync tries
synchub sync --all
synchub sync idalia --pull       # Descarga segura desde la nube
synchub sync --all --poweroff    # Sincroniza y apaga al concluir

# Añadir un objetivo colaborativo (crea /z-drive/<nombre> con contrato compartido)
synchub add proyectos

# Retirar un objetivo (desactiva timer y borra su .conf)
synchub remove proyectos

# Poda manual de snapshots GFS
synchub prune-snapshots gracie
```

### Política de retención GFS (*Grandfather-Father-Son*)

```text
TIEMPO ->  [ Últimas 12h ] ---> [ Últimos 7d ] ---> [ Últimas 4 semanas ] ---> [ Últimos 3 meses ]
                 |                    |                       |                         |
RETENCIÓN   1 por hora           1 por día              1 por semana               1 por mes
           (12 snapshots)       (7 snapshots)          (4 snapshots)              (3 snapshots)
```

- Cobertura de hasta 90 días con snapshots CoW en Btrfs (costo inicial cercano a cero) y poda automática tras cada sincronización local.

### Automatización por hardware con `udev`

1. **Regla udev (`/usr/lib/udev/rules.d/99-almacen-btrfs.rules`):**
   ```udev
   ACTION=="add|change", SUBSYSTEM=="block", ENV{ID_FS_LABEL}=="ALMACEN_BTRFS", TAG+="systemd"
   ```
2. **Servicio enlazado (`/usr/lib/systemd/system/synchub-btrfs-attach.service`):**
   - Al montar el disco externo etiquetado `ALMACEN_BTRFS`, dispara `/usr/bin/synchub sync tries --local-only`, genera un snapshot CoW y actualiza el respaldo local en caliente.

## Verificación

```bash
bash scripts/test-chezmoi-slice.sh
bash scripts/test-shared-acl.sh
```
