#!/usr/bin/env bash
# Instala los dos dúos de Arch Linux desde sus repositorios -arch:
#   - shared_dir (>= 0.3.4) desde haku-os/aur-shared_dir-arch (master)
#   - synchub (>= 0.1.0-2) desde haku-os/aur-synchub-arch (main)
set -Eeuo pipefail

SHARED_DIR_MIN_VER="0.3.4"
SHARED_DIR_ARCH_REPO="https://github.com/haku-os/aur-shared_dir-arch.git"
SHARED_DIR_ARCH_BRANCH="master"

SYNCHUB_MIN_VER="0.1.0-2"
SYNCHUB_ARCH_REPO="https://github.com/haku-os/aur-synchub-arch.git"
SYNCHUB_ARCH_BRANCH="main"

installed_version() {
  local pkg="$1"
  pacman -Q "$pkg" 2>/dev/null | awk '{print $2}' || true
}

needs_install() {
  local pkg="$1"
  local min_ver="${2:-}"
  local current
  current="$(installed_version "$pkg")"
  if [[ -z "$current" ]]; then
    return 0
  fi
  if [[ -n "$min_ver" ]] && [[ "$(vercmp "$current" "$min_ver")" -lt 0 ]]; then
    return 0
  fi
  return 1
}

install_from_arch_repo() {
  local repo_url="$1"
  local branch="$2"
  local build_dir
  build_dir="$(mktemp -d)"
  trap 'rm -rf "$build_dir"' RETURN

  git clone --depth 1 --branch "$branch" "$repo_url" "$build_dir/pkg" >/dev/null
  (
    cd "$build_dir/pkg"
    makepkg -si --noconfirm
  )
}

if needs_install shared_dir "$SHARED_DIR_MIN_VER"; then
  install_from_arch_repo "$SHARED_DIR_ARCH_REPO" "$SHARED_DIR_ARCH_BRANCH"
fi

if needs_install synchub "$SYNCHUB_MIN_VER"; then
  install_from_arch_repo "$SYNCHUB_ARCH_REPO" "$SYNCHUB_ARCH_BRANCH"
fi
