#!/usr/bin/env bash
# Habilita y arranca rclone-gdrive-mount.service solo después de que shared_dir
# haya creado /z-drive/cloud con el contrato compartido.
set -Eeuo pipefail

system_root="${HAKU_SYSTEM_ROOT:-/}"
path_prefix=""
if [[ "$system_root" != / ]]; then
  path_prefix="${system_root%/}"
fi

cloud_dir="${path_prefix}/z-drive/cloud"
if [[ ! -d "$cloud_dir" ]]; then
  printf 'ERROR: %s no existe; shared_dir debe crearlo antes de arrancar rclone-gdrive-mount.service\n' "$cloud_dir" >&2
  exit 1
fi

sudo systemctl enable --now rclone-gdrive-mount.service
