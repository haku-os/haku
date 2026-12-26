---
date: 2026-12-26
tags: [haku, arquitectura, duo-repo, empaquetado, pacman]
summary: Qué es un dúo de repositorios, qué hace cada repo -arch, y qué herramientas de este slice quedaron migradas y qué dejan en la PC.
---

Este runbook fija el estándar para sacar herramientas del sistema hacia paquetes Pacman, y dice cuáles dúos de este slice ya están migrados y qué modifican en la PC.

## Qué es un dúo

Un dúo son dos repositorios para una misma herramienta.

1. **Repositorio de producto.** Tiene el código, los assets, las pruebas y un `Makefile` con `DESTDIR`. Se versiona con tags (`v0.3.6`). No tiene `PKGBUILD`.
2. **Repositorio `-arch`.** Tiene el `PKGBUILD`, `.SRCINFO` y, si hace falta, un `.install`. Su trabajo es construir el paquete Pacman a partir de un tag o commit fijado del producto, e instalar esos archivos en rutas del sistema.

El `-arch` no crea carpetas compartidas, no clona repositorios y no deja enlaces en los homes. Eso lo hace el comando del producto, después de que el paquete ya está instalado, y lo dispara chezmoi en `haku`.

La razón es una sola puerta a `/usr/`. Ningún binario, demonio ni unidad se copia a mano a `/usr/local/bin` o `/etc/systemd/system`. Entra como paquete.

## Cómo se decide el arquetipo

- **Arquetipo A.** Herramienta que se invoca, termina y no necesita servicio. Destino típico: `/usr/bin/`, `/usr/share/applications/`, `/usr/share/icons/`.
- **Arquetipo B.** Demonio, watcher, timer, regla udev o permisos que siguen vivos bajo systemd. Destino típico: `/usr/bin/`, `/opt/<paquete>/`, `/usr/lib/systemd/system/`, `/usr/lib/udev/rules.d/`.

Los dos dúos migrados en este slice son arquetipo B.

## Dúos migrados en este slice

### 1. Carpetas compartidas: `shared_dir`

| Pieza | Repositorio | Para qué sirve |
| --- | --- | --- |
| Producto | [haku-os/aur-shared_dir](https://github.com/haku-os/aur-shared_dir) | Contiene `shared_dir`, la reparación de permisos, los watchers y los assets de enlaces, wrappers y Android. El comando `shared_dir --slice` es el único creador y reparador de las carpetas compartidas de este slice. |
| Paquete | [haku-os/aur-shared_dir-arch](https://github.com/haku-os/aur-shared_dir-arch), rama `master` | Construye el paquete `shared_dir`. La versión empaquetada es `0.3.6-1`, desde el tag `v0.3.6`. |

Qué instala el paquete `shared_dir` en la PC:

- `/usr/bin/shared_dir`
- `/usr/bin/fix_shared_dir_perms.sh`
- watchers en `/usr/bin`: `z-perms_watcher.sh`, `z-drive-perms_watcher.sh`, `zt-perms_watcher.sh`, `z-home-repos-perms_watcher.sh`, `android-sdk-perms_watcher.sh`, `android-projects-perms_watcher.sh`
- unidades en `/usr/lib/systemd/system`: `z-perms`, `z-drive-perms`, `zt-perms`, `z-home-repos-perms`, `android-sdk-perms` y `android-projects-perms`, cada una con `.service` y `.timer`
- el árbol del producto en `/opt/shared_dir/`, incluidos los wrappers de Neovim y los archivos de variables de Android
- `/usr/share/applications/shared_dir.desktop`

Qué hace después `shared_dir --slice`, cuando chezmoi lo corre con sudo:

- crea o repara las 31 carpetas del slice con `root:wheel`, modo `2770` y ACL de `wheel`, salvo `/opt/src`
- clona los repositorios del slice si faltan, sin pisar un clon que ya existe
- deja los enlaces del sistema, de cada home de `wheel` (excepto `root`, incluido `omarchy`) y de `/etc/skel`. Si la ruta del enlace ya es un directorio vacío, lo reemplaza por el enlace; si tiene contenido, o si es un archivo que no es enlace, lo deja y avisa. `omarchy` no es una excepción: recibe los mismos enlaces de home que el resto de `wheel`
- instala los wrappers `/usr/local/bin/nvim`, `rvim`, `cvim`, `2kvim` y `craftvim`
- instala las variables de Android
- registra `safe.directory`
- crea la papelera XDG

El detalle de cada carpeta, clon y enlace está en [[Carpetas compartidas y synchub]].

### 2. Sincronización y montaje cloud: `synchub`

| Pieza | Repositorio | Para qué sirve |
| --- | --- | --- |
| Producto | [haku-os/aur-synchub](https://github.com/haku-os/aur-synchub) | Contiene el comando `synchub`, los objetivos declarativos, las unidades, la regla udev y la lógica de sincronización con rclone. |
| Paquete | [haku-os/aur-synchub-arch](https://github.com/haku-os/aur-synchub-arch), rama `main` | Construye el paquete `synchub`. La versión empaquetada es `0.2.1-1` (release `v0.2.1`), con objetivo `vaughan` (`cloud_mode="copy"`), `synchub all`, `synchub watch` (`synchub-watch@.service`), `status --json`, GitHub SSoT en `tries`, bootstrap híbrido Btrfs→Drive de 3 pasos, `Environment=RCLONE_CONFIG=/etc/rclone/rclone.conf` en sus unidades, modo reposo sin TTY y entrega de `/etc/skel/.config/rclone/rclone.conf` en `synchub.install`. |

Qué instala el paquete `synchub` en la PC:

- `/usr/bin/synchub`
- `/etc/synchub/targets.d/boveda.conf`, `idalia.conf`, `tries.conf`, `uploads-gracie.conf` y `vaughan.conf`
- `/usr/lib/systemd/system/synchub@.service`, `synchub@.timer` y `synchub-watch@.service`
- `/usr/lib/systemd/system/synchub-btrfs-attach.service`
- `/usr/lib/udev/rules.d/99-almacen-btrfs.rules`
- `/etc/rclone/exclusiones-sync.txt`, `sync-idalia.conf` y `sync-uploads-gracie.conf`
- `RCLONE_CONFIG=/etc/rclone/rclone.conf` en `/etc/environment.d/20-rclone.conf`, `/etc/profile.d/20-rclone.sh` y `/etc/fish/conf.d/rclone.fish`
- `/etc/fuse.conf`, con `user_allow_other`
- `/etc/skel/.config/rclone/rclone.conf -> /etc/rclone/rclone.conf` (desde `synchub.install`)
- `/usr/lib/systemd/system/rclone-gdrive-mount.service`

Instalar el paquete no habilita esas unidades. Chezmoi las habilita después, y solo el montaje de rclone, cuando `/z-drive/cloud` ya existe.

`synchub add <nombre>` crea `/z-drive/<nombre>` con el contrato compartido. No crea enlaces en `/home/*` ni en `/etc/skel`. Esos enlaces los deja `shared_dir`.

## Quién aplica esto en la PC

`haku`, con `chezmoi` y raíz en `dotfiles/` (`.chezmoidata/*.yaml` + `.chezmoiscripts/` con `run_onchange_`), orquesta los dos paquetes y el dúo de carpetas:

1. Instala o actualiza `shared_dir` (`>= 0.3.6` desde `aur-shared_dir-arch`) y `synchub` (`>= 0.2.1-1` desde `aur-synchub-arch`, que deja `/etc/skel/.config/rclone/rclone.conf`).
2. Corre `sudo shared_dir --slice --no-monitoring`.
3. Deja `~/.config/rclone/rclone.conf` apuntando a `/etc/rclone/rclone.conf`.
4. Habilita y arranca los watchers de permisos, después de que existan las seis raíces vigiladas.
5. Habilita el montaje de Google Drive si existe `/z-drive/cloud`. Lo arranca solo si `/etc/rclone/rclone.conf` define `[gdrive]`.
6. Habilita los 5 timers `synchub@*.timer`, `synchub-watch@tries.service` y `synchub-btrfs-attach.service` desde `dotfiles/.chezmoidata/synchub.yaml` (los arranca solo si `/etc/rclone/rclone.conf` define `[gdrive]`).

El resultado carpeta por carpeta está en [[Carpetas compartidas y synchub]].

### 3. Configuración base de VS Code: `vscode-config` (Arquetipo A)

| Pieza | Repositorio | Para qué sirve |
| --- | --- | --- |
| Producto | [haku-os/aur-vscode-config](https://github.com/haku-os/aur-vscode-config) | Plantillas saneadas (`settings.json`, `keybindings.json`, `extensions.txt`), scripts auxiliares y CLI `seed-vscode-config` con log por usuario en `$XDG_STATE_HOME/vscode-config/`. |
| Paquete | [haku-os/aur-vscode-config-arch](https://github.com/haku-os/aur-vscode-config-arch), rama `main` | Construye el paquete `vscode-config` (`0.1.0-1`, sin unidades `systemd`). |

Instala `/usr/bin/seed-vscode-config` y `/usr/share/vscode-config/`. Se declara en `dotfiles/.chezmoidata/duos.yaml` y se invoca desde `dotfiles/.chezmoiscripts/30-editors/run_after_seed-vscode-config.sh.tmpl`. Detalle en [[Repositorios y sembrado de VS Code]].
