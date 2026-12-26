---
date: 2026-12-26
tags: [haku, repos, z-home-repos, vscode, duo-repo, ravn-wt, forkhub]
summary: Cómo conviven shared_dir, rf-repos-sync (ravn-wt), forkhub y el dúo vscode-config (Arquetipo A) en Slice 11.
---

Esta nota documenta el cierre del **Slice 11 — `/z-home-repos`**.

## 1. Separación de responsabilidades en `/z-home-repos`

| Pieza | Nivel | Qué resuelve |
| --- | --- | --- |
| `shared_dir` (`haku-os/aur-shared_dir`) | Sistema (dúo Arquetipo B) | Crea `/z-home-repos` con permisos/ACL y registra `safe.directory` para `/z`, `/zt`, `/z-drive` y `/z-home-repos`. |
| `forkhub.timer` (`haku-os/aur-forkhub`) | Sistema (`/etc/forkhub/repos.d/*.conf`) | Audita y sincroniza **forks contra sus upstreams** (19 repos declarados). Habilitado vía `workstation-converge --layer 07`. |
| `rf-repos-sync.timer` (`ravn-wt sync --github`) | Usuario (`~/.config/ravn-wt/sync.conf`) | Sincroniza la **flota de clones bare en `/z-home-repos` contra GitHub** (descubrimiento, prune, caché `pushed_at`, cooldown multiusuario y `ff-only`). |

`forkhub.timer` y `rf-repos-sync.timer` no hacen lo mismo: uno resuelve `forks ↔ upstream` y el otro `clones en /z-home-repos ↔ GitHub`. Consolidarlos en un único timer queda como decisión futura fuera de este slice.

## 2. Dúo `vscode-config` (Arquetipo A)

- **Producto:** [haku-os/aur-vscode-config](https://github.com/haku-os/aur-vscode-config) (tag `v0.1.0`).
- **Paquete Arch:** [haku-os/aur-vscode-config-arch](https://github.com/haku-os/aur-vscode-config-arch) (`0.1.0-1`), declarado en `dotfiles/.chezmoidata/duos.yaml` (no en `packages.json`).
- **Qué instala:** `/usr/bin/seed-vscode-config` y `/usr/share/vscode-config/` (`settings.json`, `keybindings.json`, `extensions.txt`, scripts auxiliares y docs).
- **Exclusiones del repo privado original (`rf-2027/cursor-config`, archivado):** `.fonts/` (`Operator-caska*.ttf`), `backups/`, `extensions_backups/`, `todo.txt` y `_VSCode_Rice/extensions-code-insiders-04-apr-23.list`.
- **Log por usuario:** `${XDG_STATE_HOME:-$HOME/.local/state}/vscode-config/extension_install_err.log` (elimina el archivo compartido en `/tmp`).

## 3. Orquestación en `haku`

- `dotfiles/.chezmoidata/duos.yaml` — declara `vscode-config >= 0.1.0-1`.
- `dotfiles/.chezmoidata/mcp-servers.json` — catálogo unificado de MCPs y grupo `personal-agents`.
- `dotfiles/dot_config/ravn-wt/sync.conf` — configuración declarativa de `rf-repos-sync`.
- `dotfiles/.chezmoiscripts/07-timers/run_onchange_after_46-install-repos-sync.sh.tmpl` — instala y habilita `rf-repos-sync.{service,timer}` de usuario.
- `dotfiles/.chezmoiscripts/30-editors/run_after_seed-vscode-config.sh.tmpl` — ejecuta `/usr/bin/seed-vscode-config` para cada usuario del grupo `personal-agents`.

## 4. Pruebas

```bash
bash scripts/test-repos-sync-slice.sh
bash scripts/test-seed-vscode-config-slice.sh
```
