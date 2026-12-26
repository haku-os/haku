---
date: 2026-12-26
tags: [haku, capturas, zt, satty, niri]
summary: Configuración de capturas en /zt (satty y clavis-screenshot-annotate.sh) migrada en Slice 12.
---

Esta nota documenta el **Slice 12 — capturas en `/zt`**.

## Qué vive en `haku`

- `dotfiles/dot_config/satty/config.toml` → `output-filename = "/zt/Screenshot from %Y-%m-%d %H-%M-%S.png"` (`save-after-copy = true`, `actions-on-enter = ["save-to-clipboard", "save-to-file", "exit"]`).
- `dotfiles/dot_local/bin/executable_clavis-screenshot-annotate.sh` → captura de área interactiva con `slurp`, `grim` y `satty --filename -` sin `mkdir -p /zt` (`/zt` la crea el dúo `shared_dir`).

No hay subcarpeta de capturas: tanto `satty` como `niri` escriben directo en `/zt`.

## Pendiente en `rf-dotfiles` (slice de `niri`)

`.personal/niri/config.kdl` contiene todo el config de `niri` (no solo capturas), por eso permanece en `rf-2027/rf-dotfiles` hasta el slice correspondiente:

- `screenshot-path "/zt/Screenshot from %Y-%m-%d %H-%M-%S.png"` (línea 322)
- `window-rule` flotante para `com.gabm.satty` / `satty` (línea 359)
- keybind `Shift+Print` → `clavis-screenshot-annotate.sh` (línea 729)

## Pruebas

```bash
bash scripts/test-screenshots-slice.sh
```
