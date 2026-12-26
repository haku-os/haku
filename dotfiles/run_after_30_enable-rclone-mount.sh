#!/usr/bin/env bash
# Habilita y arranca rclone-gdrive-mount.service solo después de que shared_dir
# haya creado /z-drive/cloud con el contrato compartido.
# Si /etc/rclone/rclone.conf todavía no define el remoto [gdrive] (máquina limpia),
# habilita la unidad sin arrancarla para no fallar chezmoi apply ni entrar en bucle.
set -Eeuo pipefail

system_root="${HAKU_SYSTEM_ROOT:-/}"
path_prefix=""
if [[ "$system_root" != / ]]; then
  system_root="${system_root%/}"
  path_prefix="$system_root"
fi

cloud_dir="${path_prefix}/z-drive/cloud"
if [[ ! -d "$cloud_dir" ]]; then
  printf 'ERROR: %s no existe; shared_dir debe crearlo antes de arrancar rclone-gdrive-mount.service\n' "$cloud_dir" >&2
  exit 1
fi

rclone_conf="${path_prefix}/etc/rclone/rclone.conf"
if sudo test -r "$rclone_conf" && sudo grep -Eq '^[[:space:]]*\[gdrive\][[:space:]]*$' "$rclone_conf"; then
  sudo systemctl enable --now rclone-gdrive-mount.service
else
  sudo systemctl enable rclone-gdrive-mount.service
  printf 'AVISO: %s no define [gdrive]; rclone-gdrive-mount.service quedó habilitado sin arrancar hasta configurar el remoto.\n' "$rclone_conf"
fi
