#!/usr/bin/env bash
# Habilita y arranca los watchers, timers y unidades del dúo shared_dir
# después de que shared_dir cree y repare las carpetas.
set -Eeuo pipefail

system_root="${HAKU_SYSTEM_ROOT:-/}"
path_prefix=""
if [[ "$system_root" != / ]]; then
  path_prefix="${system_root%/}"
fi

monitored_dirs=(
  /z
  /z-drive
  /z-home-repos
  /zt
  /z/android-projects
  /opt/android-sdk
)

for rel in "${monitored_dirs[@]}"; do
  target="${path_prefix}${rel}"
  if [[ ! -d "$target" ]]; then
    printf 'ERROR: %s no existe; shared_dir debe crearlo antes de habilitar los watchers\n' "$target" >&2
    exit 1
  fi
done

watcher_units=(
  z-perms
  z-drive-perms
  z-home-repos-perms
  zt-perms
  android-projects-perms
  android-sdk-perms
)

for unit in "${watcher_units[@]}"; do
  sudo systemctl enable --now "${unit}.service" "${unit}.timer"
done
