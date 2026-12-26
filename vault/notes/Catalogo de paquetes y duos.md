---
date: 2026-12-26
tags: [haku, paquetes, duos, chezmoi]
summary: Frontera entre paquetes de terceros y dúos propios en haku, y el orden en que chezmoi los instala.
---

# Catálogo de paquetes y dúos

Esta nota define la frontera entre paquetes de terceros y productos propios en `haku`:

| Fuente | Dueño | Qué declara | Cuándo corre |
| --- | --- | --- | --- |
| `dotfiles/.chezmoidata/packages.json` | Terceros (repos oficiales, `[omarchy]`, `[omarchy-personal]` y AUR) | Listas `packages.official`, `packages.personal` y `packages.aur` | `00-base/run_onchange_before_05-install-packages.sh.tmpl` |
| `dotfiles/.chezmoidata/duos.yaml` | Productos propios (`haku-os`) | Paquetes `aur-*-arch`, versión mínima y rama (`shared_dir`, `synchub`, `google-dev`, `forkhub`, `workstation-converge`, `aur-secrets`) | `00-duos/run_onchange_before_10-install-duos.sh.tmpl` |

## Orden de ejecución

`chezmoi` ejecuta los scripts `run_onchange_before_*` en orden lexicográfico:

1. **`00-base/run_onchange_before_05-install-packages.sh.tmpl`**: sincroniza paquetes de terceros desde `packages.json`.
2. **`00-duos/run_onchange_before_10-install-duos.sh.tmpl`**: instala o actualiza los dúos propios desde `duos.yaml`.
3. **`10-storage/*`**: converge carpetas compartidas y habilita unidades del sistema.

## Reglas del catálogo

- `packages.json` conserva las tres claves: `official`, `personal` y `aur`.
- Se admiten entradas con prefijo `repo/paquete` (por ejemplo `omarchy/hermes-desktop`): el instalador verifica el paquete base con `pacman -Qi` y pasa el prefijo completo a `pacman -Si` y `pacman -S`.
- No debe contener lógica ajena a la instalación de paquetes (ni `archlinux-java`, ni `sdkmanager`, ni ajustes de permisos, ni clonado de repositorios).
- Si no hay privilegios `sudo` directos, el instalador avisa y sale en `0`. Con `HAKU_APPLY_FULL=1` falla explícitamente.
- Como usa `run_onchange_`, una segunda corrida de `chezmoi apply` sin cambios en `packages.json` es un no-op instantáneo.

## Verificación

```bash
bash scripts/test-packages-slice.sh
bash scripts/test-chezmoi-slice.sh
```
