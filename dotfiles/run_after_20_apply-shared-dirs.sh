#!/usr/bin/env bash
# Ejecuta el dúo shared_dir para crear y reparar las carpetas compartidas del slice
# y deja el enlace de rclone en /etc/skel para cuentas nuevas.
set -Eeuo pipefail

system_root="${HAKU_SYSTEM_ROOT:-/}"
path_prefix=""
if [[ "$system_root" != / ]]; then
  system_root="${system_root%/}"
  path_prefix="$system_root"
fi

opt_src_owner="${BUILD_USER:-${SUDO_USER:-${USER:-$(id -un)}}}"
shared_dir_args=(--slice --no-monitoring --root "$system_root")
if [[ -n "$opt_src_owner" && "$opt_src_owner" != root ]]; then
  shared_dir_args+=(--owner "$opt_src_owner")
fi

sudo shared_dir "${shared_dir_args[@]}"

# shared_dir corre con sudo y crea directorios padre y symlinks bajo $HOME;
# devolver su propiedad al usuario evita dejar subcarpetas de $HOME como root:root.
if [[ "$(id -u)" -ne 0 && -n "${HOME:-}" && -d "$HOME" ]]; then
  owner_uid="$(id -u)"
  owner_gid="$(id -g)"
  home_paths=(
    _boveda
    Cloud
    Idalia
    Uploads-Gracie
    Vaughan
    Work
    Work/tries
    Android
    Android/Sdk
    .local/share/clavis
    .local/share/clavis/wallpapers
    .local/share/clavis/wallpapers/video
    Pictures/Wallpapers
    Pictures/Wallpapers/collection
    Pictures/Wallpapers/video
    .config/noctalia
    .config/noctalia/wallpapers
  )
  for rel in "${home_paths[@]}"; do
    target="${HOME}/${rel}"
    if [[ -e "$target" || -L "$target" ]]; then
      sudo chown -h "${owner_uid}:${owner_gid}" "$target"
    fi
  done
fi

skel_rclone_dir="${path_prefix}/etc/skel/.config/rclone"
sudo mkdir -p "$skel_rclone_dir"
sudo ln -sfn /etc/rclone/rclone.conf "${skel_rclone_dir}/rclone.conf"
