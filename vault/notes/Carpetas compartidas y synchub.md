---
date: 2026-12-26
tags: [haku, runbook, shared-dir, synchub, chezmoi, btrfs-gfs, udev]
summary: "Resultado de correr el runbook de haku: paquetes, carpetas creadas, clones, enlaces, wrappers, papelera y suite synchub."
---

Esta nota dice qué queda en la PC si se corre el runbook de `haku` en la rama `migracion`. Chezmoi, con raíz en `dotfiles/`, instala los dos dúos, aplica las carpetas compartidas, habilita los watchers y habilita el montaje de Google Drive.

## Contrato de las carpetas

- Dueño y grupo: `root:wheel`
- Modo: `2770`. No se usa `2775`.
- ACL: `g:wheel:rwx` y ACL default `d:g:wheel:rwx`
- Excepción: `/opt/src` conserva el dueño que compila, grupo `wheel`, modo `2770`
- Un punto de montaje ya montado no se modifica
- La papelera compartida es `<raíz>/.Trash`, modo `3770`
- La papelera por usuario es `<punto-de-montaje>/.Trash-<uid>/{files,info}`, modo `0700`, dueño de ese usuario, para cada miembro de `wheel`

## Orden del runbook

Los datos del slice son declarativos en `dotfiles/.chezmoidata/` (`duos.yaml` y `storage.yaml`) y los scripts `run_onchange_` viven bajo `dotfiles/.chezmoiscripts/` compartiendo `dotfiles/.chezmoitemplates/haku-lib.sh`. Si los manifiestos no cambian, `chezmoi apply` termina sin re-ejecutarlos; cualquier cambio de versión o unidad dispara solo las fases afectadas.

1. `dotfiles/.chezmoiscripts/00-duos/run_onchange_before_10-install-duos.sh.tmpl` instala o actualiza `shared_dir` (`>= 0.3.6` desde `haku-os/aur-shared_dir-arch`) y `synchub` (`>= 0.2.0-1` desde `haku-os/aur-synchub-arch`, que también deja `/etc/skel/.config/rclone/rclone.conf -> /etc/rclone/rclone.conf`).
2. `dotfiles/.chezmoiscripts/10-storage/run_onchange_before_20-converge-shared-dirs.sh.tmpl` corre `sudo shared_dir --slice --no-monitoring` antes de aplicar dotfiles de usuario.
3. `dotfiles/dot_config/rclone/symlink_rclone.conf` deja `~/.config/rclone/rclone.conf` apuntando a `/etc/rclone/rclone.conf`.
4. `dotfiles/.chezmoiscripts/10-storage/run_onchange_after_25-enable-watchers.sh.tmpl` exige que existan las 6 rutas declaradas en `storage.yaml` y ejecuta `systemctl enable --now` sobre sus servicios y timers de permisos.
5. `dotfiles/.chezmoiscripts/10-storage/run_onchange_after_30-enable-rclone-mount.sh.tmpl` exige que exista `/z-drive/cloud`. Si `/etc/rclone/rclone.conf` define `[gdrive]`, habilita y arranca `rclone-gdrive-mount.service`; si no, la habilita sin arrancarla.
6. `dotfiles/.chezmoiscripts/10-storage/run_onchange_after_35-enable-synchub.sh.tmpl` habilita los 5 temporizadores `synchub@*.timer` (`boveda`, `idalia`, `tries`, `uploads-gracie`, `vaughan`), `synchub-watch@tries.service` y `synchub-btrfs-attach.service` desde `dotfiles/.chezmoidata/synchub.yaml` (con `--now` solo si `[gdrive]` está definido).

## Carpetas que crea el slice

`shared_dir --slice` crea estas 31 rutas si faltan, y les aplica el contrato si ya existen.

| Ruta | Por qué existe |
| --- | --- |
| `/z` | Raíz compartida de los usuarios de `wheel`. |
| `/z/nvims` | Configuraciones compartidas de Neovim. |
| `/z/wallpaper-collection` | Fondos y videos compartidos. |
| `/z/wallpaper-collection/favorites` | La crea el slice dentro de la colección de wallpapers. |
| `/z/android-projects` | Proyectos Android compartidos. |
| `/opt/android-sdk` | SDK de Android compartido. |
| `/z-home-repos` | Home Repos y raíz de trabajo de repositorios. |
| `/z-home-repos/.bare` | Clones bare de `/z-home-repos`. |
| `/z-home-repos/repos` | Worktrees de `/z-home-repos`. |
| `/zt` | Zona efímera. No es para clones permanentes. |
| `/zt/.tmp` | Temporal de esa zona. |
| `/zt/subq-setup` | La crea el slice bajo `/zt`. |
| `/zt/yt-downloads` | La crea el slice bajo `/zt`. |
| `/z-drive` | Espacio colaborativo sincronizado. |
| `/z-drive/tries` | Experimentos y proyectos de código. En el home se ve como `Work/tries`. |
| `/z-drive/vaughan` | Recursos de Vaughan. |
| `/z-drive/idalia` | Biblioteca multimedia de Idalia. |
| `/z-drive/uploads-gracie` | Transferencias y subidas. |
| `/z-drive/boveda` | Bóveda privada. En el home se ve como `_boveda`. |
| `/z-drive/cloud` | Punto de montaje de Google Drive. En el home se ve como `Cloud`. |
| `/z/pixel-art` | La crea el slice bajo `/z`. |
| `/z/kaku-board` | La crea el slice bajo `/z`. |
| `/z/kaku-board-sync` | La crea el slice bajo `/z`. |
| `/z/vaults` | Vaults de documentación compartidos. |
| `/z/appimages` | La crea el slice bajo `/z`. |
| `/z/sincronizacion-backup` | Respaldos de la sincronización. |
| `/z/haku-subq-setup` | La crea el slice bajo `/z`. |
| `/z/repos` | Worktrees históricos. La topología vigente es `/z-home-repos/repos`. Se sigue creando. |
| `/z/bare` | Bares históricos. La topología vigente es `/z-home-repos/.bare`. Se sigue creando. |
| `/z/PJ-NIRI-rf-omarchy-workstation` | Copia compartida del vault de workstation. |
| `/opt/src` | Fuentes de compilación. Dueño: quien compila. Grupo: `wheel`. |

Si ya existen, también aplica el contrato, sin crearlas, a `/z/pj-omarchy`, `/z/wallpaper-collection/video_originals` y `/z-drive/.sync-state`.

## Clones

Si el destino no es un clon, lo clona. Si ya es un clon, lo deja.

| Destino | Origen |
| --- | --- |
| `/z/rf-dotfiles` | `https://github.com/robert-flo/rf-dotfiles.git` |
| `/z/wallpaper-collection` | `https://github.com/robert-flo/wallpaper-collection.git` |
| `/z/pj-omarchy` | `https://github.com/robert-flo/pj-omarchy.git` |
| `/z/nyxuri` | `https://github.com/robert-flo/PJ-NIRI-fo-nyxuri.git`, rama `personal` |
| `/z/nyxuri-upstream` | `https://github.com/ech678/Nyxuri.git` |
| `/z/nvims/rvim` | `https://github.com/robert-flo/rvim.git` |
| `/z/nvims/dotfiles-craftzdog` | `https://github.com/robert-flo/dotfiles-craftzdog.git`, rama `personal` |
| `/z/nvims/nvim2k` | `https://github.com/2KAbhishek/nvim2k.git` |

## Enlaces

En el sistema:

| Enlace | Destino |
| --- | --- |
| `/z/fo-omarchy` | `/z/pj-omarchy/fo-omarchy` |
| `/z/fork-docs` | `/z/pj-omarchy/rf-fork-docs` |
| `/z/nvims/nvim` | `/z/nvims/rvim` |
| `/z/nvims/2kvim` | `/z/nvims/nvim2k` |
| `/z/nvims/cvim` | `/z/nvims/dotfiles-craftzdog/dot_config/nvim` |

En cada home de un miembro de `wheel`, excepto `root`, y en `/etc/skel`:

| Enlace | Destino |
| --- | --- |
| `_boveda` | `/z-drive/boveda` |
| `Cloud` | `/z-drive/cloud` |
| `Idalia` | `/z-drive/idalia` |
| `Uploads-Gracie` | `/z-drive/uploads-gracie` |
| `Vaughan` | `/z-drive/vaughan` |
| `Work/tries` | `/z-drive/tries` |
| `Android/Sdk` | `/opt/android-sdk` |
| `.local/share/clavis/wallpapers/video` | `/z/wallpaper-collection/video` |
| `Pictures/Wallpapers/collection` | `/z/wallpaper-collection` |
| `Pictures/Wallpapers/video` | `/z/wallpaper-collection/video` |
| `.config/noctalia/wallpapers` | `/z/wallpaper-collection` |

Si el enlace ya existe, se reemplaza. Si en esa ruta ya hay un directorio vacío, se reemplaza por el enlace. Si el directorio tiene contenido, o si hay un archivo que no es enlace, se deja y se avisa. Esto vale en cada home de un miembro de `wheel` (excepto `root`), incluido `omarchy`, y en `/etc/skel`. No hay excepción para `omarchy`: recibe los mismos enlaces de home que el resto de `wheel`. En cada home, esos enlaces y sus carpetas padre quedan a nombre de ese usuario.

Enlaces de configuración de `rclone`:

| Enlace | Destino | Quién lo entrega |
| --- | --- | --- |
| `~/.config/rclone/rclone.conf` | `/etc/rclone/rclone.conf` | `chezmoi` (`dotfiles/dot_config/rclone/symlink_rclone.conf`) |
| `/etc/skel/.config/rclone/rclone.conf` | `/etc/rclone/rclone.conf` | paquete `synchub` (`haku-os/aur-synchub-arch`, `synchub.install`) |

## Wrappers, Android y Git

Wrappers en `/usr/local/bin`:

| Comando | Qué abre |
| --- | --- |
| `nvim` | Neovim con `NVIM_APPNAME=rvim` y `XDG_CONFIG_DIRS=/z/nvims` |
| `rvim` | Neovim con `NVIM_APPNAME=rvim` |
| `cvim` | Neovim con `NVIM_APPNAME=cvim` |
| `craftvim` | Neovim con `NVIM_APPNAME=cvim` |
| `2kvim` | Neovim con `NVIM_APPNAME=2kvim` |

Variables de Android en `/etc/environment.d/10-android.conf`, `/etc/profile.d/android.sh` y `/etc/fish/conf.d/android.fish`:

- `ANDROID_HOME=/opt/android-sdk`
- `ANDROID_USER_HOME=$HOME/.android`
- `ANDROID_PROJECTS_DIR=/z/android-projects`

`safe.directory` del sistema, cada ruta y su `/*`: `/z`, `/z-drive`, `/zt`, `/z-home-repos`, `/opt/android-sdk`, `/z/android-projects`, `/opt/src`, `/z/pj-omarchy`, `/z/nvims`.

Papelera `<raíz>/.Trash` en `/z`, `/z-drive`, `/zt`, `/z-home-repos`, `/opt/android-sdk` y `/z/android-projects`.

## Suite `synchub`

`synchub` sincroniza por objetivos declarativos en `/etc/synchub/targets.d/<nombre>.conf`, con `synchub@.service` y `synchub@.timer`.

| Objetivo | Archivo | Origen local | Destino remoto | Qué hace |
| --- | --- | --- | --- | --- |
| `tries` | `tries.conf` | `/z-drive/tries` | `gdrive:gracie` y Btrfs | GitHub SSoT preventivo (`git_ssot=true`), snapshots GFS y watcher (`synchub-watch@tries.service`, debounce 300s). |
| `idalia` | `idalia.conf` | `/z-drive/idalia` | `gdrive:Idalia` y Btrfs | Biblioteca multimedia con bootstrap híbrido Btrfs→Drive de 3 pasos. |
| `vaughan` | `vaughan.conf` | `/z-drive/vaughan` | `gdrive:vaughan` y Btrfs | Recursos y multimedia (~105 GB) con bootstrap híbrido Btrfs→Drive de 3 pasos y snapshots GFS. |
| `uploads-gracie` | `uploads-gracie.conf` | `/z-drive/uploads-gracie` | `gdrive:Uploads-Gracie` | Subidas. |
| `boveda` | `boveda.conf` | `/z-drive/boveda` | `gdrive_boveda:` | Bóveda cifrada AES-256. |

```bash
synchub status
synchub status --json
synchub sync tries
synchub all --replica --dry-run
synchub all --poweroff
synchub watch tries
synchub add proyectos
synchub remove proyectos
synchub prune-snapshots gracie
```

- **Escudo anti-borrado:** si una carpeta local está vacía en modo `master`, `synchub` bloquea la subida para no borrar datos en Google Drive (en ejecución interactiva o con `--strict` sale con código `2`; bajo `systemd` sin TTY registra aviso de reposo y sale `0` para evitar fallos cada 30 min).
- **Modo seguro en `vaughan`:** en modo normal usa `rclone copy` (nunca borra en la nube); Google Drive es la fuente de verdad.
- **Reconexión de `[gdrive]` y bóveda `crypt`:** si el token OAuth expira se renueva con `rclone config reconnect gdrive:` usando `RCLONE_CONFIG=/etc/rclone/rclone.conf`; `boveda.conf` sincroniza `/z-drive/boveda` contra `gdrive_boveda:` (AES-256).
- **Alta y baja de objetivos:** `synchub add <nombre>` crea `/z-drive/<nombre>` con contrato compartido (`2770 root:wheel` + ACLs `g:wheel:rwx`) y su `.conf` sin enlazar homes ni `/etc/skel`; `synchub remove <nombre>` deshabilita el timer y borra solo el `.conf`, conservando los datos locales y sin tocar homes ni `/etc/skel`.
- **Bootstrap híbrido de 3 pasos (`vaughan`, `idalia`):** en `--pull`/`--replica`, restaura primero desde `ALMACEN_BTRFS` si existe, descarga de Google Drive solo el delta (con `--skip-links`), y replica de vuelta a Btrfs generando snapshot CoW con retención GFS.
- **GitHub SSoT (`tries`):** antes de respaldar código hacia Drive o Btrfs, ejecuta `git pull --rebase --autostash` no interactivo (`GIT_TERMINAL_PROMPT=0`) y reporta advertencia sin abortar todo el lote si un repositorio falla.
- **`synchub add`:** crea `/z-drive/<nombre>` con el contrato compartido y no enlaza homes ni `/etc/skel`.

La retención GFS guarda 1 snapshot por hora durante 12 horas, 1 por día durante 7 días, 1 por semana durante 4 semanas y 1 por mes durante 3 meses.

Si se conecta el disco `ALMACEN_BTRFS`, la regla `/usr/lib/udev/rules.d/99-almacen-btrfs.rules` dispara `synchub-btrfs-attach.service`, que corre `/usr/bin/synchub sync tries --local-only`.

## Verificación

```bash
bash scripts/test-chezmoi-slice.sh
bash scripts/test-shared-acl.sh
```
