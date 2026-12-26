---
date: 2026-12-26
tags: [haku, intel, i915, wayland]
summary: Corrección de parpadeos en gráficas Intel integradas bajo compositores Wayland, con i915 y SAGV.
---

# Hardware Intel i915 (FIFO Underrun / SAGV)

Corrección de parpadeos de pantalla en gráficas integradas Intel (por ejemplo Skylake / HD Graphics 530) bajo compositores Wayland como Niri o Hyprland, gestionada por `workstation-converge --layer 01` (`haku-os/aur-workstation-converge`).

## Separación de responsabilidades

| Capa | Dueño | Qué aplica |
| --- | --- | --- |
| Kernel / initramfs | `workstation-converge --layer 01` | `/etc/modprobe.d/i915.conf` (`options i915 enable_sagv=0`) + `mkinitcpio -P` |
| OCR global | `workstation-converge --layer 01` | `/etc/environment.d/10-ocr.conf` |
| Ajustes de compositor | `chezmoi` (`haku`) | `~/.config/niri/...` y `~/.config/hypr/...` |

## Causa raíz y verificación

En arquitecturas Intel, **SAGV** varía dinámicamente voltaje y frecuencia de RAM; el pico de latencia puede vaciar el búfer de línea de la GPU (*FIFO underrun*). Porque `i915` se carga temprano en el initramfs (`kms`), no basta con copiar el `.conf`: hay que regenerar el initramfs/UKI con `mkinitcpio -P`.

```bash
journalctl -k | grep -i "fifo underrun"
sudo cat /sys/module/i915/parameters/enable_sagv   # N = deshabilitado
workstation-converge --layer 01 --check
```
