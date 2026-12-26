#!/usr/bin/env bash
# Prueba de chezmoi del slice completo de carpetas compartidas y synchub.
# Aplica chezmoi en un entorno aislado con paquetes reales construidos con makepkg
# y valida el resultado visible en el sistema.
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXPECTED_OPT_SRC_OWNER="${BUILD_USER:-$(id -un)}"

for cmd in chezmoi makepkg bsdtar setfacl getfacl sudo mount umount mountpoint git; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    printf 'FALLA dependencia requerida no encontrada: %s\n' "$cmd" >&2
    exit 1
  fi
done

tmp_dir="$(mktemp -d)"
mount_active=false

cleanup() {
  if [[ $mount_active == true ]]; then
    sudo umount "$sandbox_root/z-drive/cloud" 2>/dev/null || true
  fi
  sudo rm -rf "$tmp_dir" 2>/dev/null || rm -rf "$tmp_dir"
}
trap cleanup EXIT

sandbox_root="$tmp_dir/root"
sandbox_home="$tmp_dir/home/tester"
sandbox_bin="$tmp_dir/bin"
sandbox_db="$tmp_dir/db"
sandbox_log="$tmp_dir/log"
mount_backing="$tmp_dir/cloud-backing"

mkdir -p \
  "$sandbox_root/etc/skel" \
  "$sandbox_root/etc/synchub/targets.d" \
  "$sandbox_root/home/tester" \
  "$sandbox_home" \
  "$sandbox_bin" \
  "$sandbox_db" \
  "$sandbox_log" \
  "$mount_backing"

# Estado inicial del sandbox: shared_dir en v0.3.0 (desactualizado) y synchub ausente.
printf 'shared_dir 0.3.0-1\n' > "$sandbox_db/installed"

# Wrappers del sandbox para aislar pacman, makepkg, systemctl y sudo del host.
cat > "$sandbox_bin/pacman" <<EOF
#!/usr/bin/env bash
set -Eeuo pipefail
db="$sandbox_db/installed"
if [[ \${1:-} == -Q && -n \${2:-} ]]; then
  awk -v pkg="\$2" '\$1 == pkg { print; found=1; exit } END { exit !found }' "\$db"
  exit \$?
fi
exit 0
EOF

cat > "$sandbox_bin/makepkg" <<EOF
#!/usr/bin/env bash
set -Eeuo pipefail
/usr/bin/makepkg --nodeps --noconfirm >/dev/null
shopt -s nullglob
pkgs=(./*.pkg.tar.*)
shopt -u nullglob
if [[ \${#pkgs[@]} -eq 0 ]]; then
  echo "makepkg sandbox: no produjo paquete" >&2
  exit 1
fi
pkg="\${pkgs[0]}"
/usr/bin/sudo bsdtar -xf "\$pkg" -C "$sandbox_root"

pkgname="\$(awk -F= '/^pkgname=/{gsub(/[\x27"]/, "", \$2); print \$2; exit}' PKGBUILD)"
pkgver="\$(awk -F= '/^pkgver=/{gsub(/[\x27"]/, "", \$2); print \$2; exit}' PKGBUILD)"
pkgrel="\$(awk -F= '/^pkgrel=/{gsub(/[\x27"]/, "", \$2); print \$2; exit}' PKGBUILD)"

grep -v "^\${pkgname} " "$sandbox_db/installed" > "$sandbox_db/installed.tmp" || true
printf '%s %s-%s\n' "\$pkgname" "\$pkgver" "\$pkgrel" >> "$sandbox_db/installed.tmp"
mv "$sandbox_db/installed.tmp" "$sandbox_db/installed"

if [[ -f synchub.install ]]; then
  /usr/bin/sudo env SYNCHUB_INSTALL_ROOT="$sandbox_root" bash -c 'source ./synchub.install && post_install'
fi

if [[ \$pkgname == synchub ]]; then
  ln -sfn "$sandbox_root/usr/bin/synchub" "$sandbox_bin/synchub"
fi
EOF

cat > "$sandbox_bin/systemctl" <<EOF
#!/usr/bin/env bash
set -Eeuo pipefail
if [[ \${1:-} == list-unit-files ]]; then
  exit 0
fi
cloud_dir="$sandbox_root/z-drive/cloud"
cloud_existed="no"
cloud_mode="none"
if [[ -d "\$cloud_dir" ]]; then
  cloud_existed="yes"
  cloud_mode="\$(stat -c '%a' "\$cloud_dir")"
fi
dir_snapshot=""
for rel in /z /z-drive /z-home-repos /zt /z/android-projects /opt/android-sdk; do
  target="$sandbox_root\$rel"
  if [[ -d "\$target" ]]; then
    dir_snapshot+=" \$rel=\$(stat -c '%a' "\$target")"
  else
    dir_snapshot+=" \$rel=missing"
  fi
done
printf 'args=%s cloud_existed=%s cloud_mode=%s dirs=%s\n' "\$*" "\$cloud_existed" "\$cloud_mode" "\${dir_snapshot# }" >> "$sandbox_log/systemctl.log"
EOF

cat > "$sandbox_bin/sudo" <<EOF
#!/usr/bin/env bash
set -Eeuo pipefail
if [[ \${1:-} == -- ]]; then
  shift
fi
case "\${1:-}" in
  systemctl)
    shift
    exec "$sandbox_bin/systemctl" "\$@"
    ;;
  shared_dir)
    shift
    exec /usr/bin/sudo -- "$sandbox_root/opt/shared_dir/shared_dir" "\$@"
    ;;
  *)
    exec /usr/bin/sudo "\$@"
    ;;
esac
EOF

chmod +x "$sandbox_bin/pacman" "$sandbox_bin/makepkg" "$sandbox_bin/systemctl" "$sandbox_bin/sudo"

# Sembrar estado previo con permisos rotos, carpetas existentes y exclusiones.
sudo mkdir -p \
  "$sandbox_root/z/demo-repo/.git" \
  "$sandbox_root/z/demo-repo/.atlas" \
  "$sandbox_root/z/pj-omarchy" \
  "$sandbox_root/z/wallpaper-collection/video_originals" \
  "$sandbox_root/z-drive/.atlas" \
  "$sandbox_root/z-drive/tries/.git" \
  "$sandbox_root/z-drive/.sync-state" \
  "$sandbox_root/z-drive/replica-demo" \
  "$sandbox_root/zt/demo-repo/.git" \
  "$sandbox_root/opt/src"

sudo chmod 2775 "$sandbox_root/z"
sudo chmod 0755 \
  "$sandbox_root/z/pj-omarchy" \
  "$sandbox_root/z/wallpaper-collection/video_originals" \
  "$sandbox_root/z-drive/.sync-state" \
  "$sandbox_root/z-drive/replica-demo" \
  "$sandbox_root/opt/src"

excluded_files=(
  "$sandbox_root/z/demo-repo/.git/config"
  "$sandbox_root/z/demo-repo/.atlas/meta"
  "$sandbox_root/z-drive/.atlas/meta"
  "$sandbox_root/z-drive/.sync-state/db"
  "$sandbox_root/z-drive/tries/.git/config"
  "$sandbox_root/zt/demo-repo/.git/config"
)
for f in "${excluded_files[@]}"; do
  printf 'sentinel\n' | sudo tee "$f" >/dev/null
  sudo chown root:root "$f"
  sudo chmod 0600 "$f"
done

fallas=0
ok() { printf 'ok   %s\n' "$*"; }
mal() { printf 'FALLA %s\n' "$*"; fallas=$((fallas + 1)); }

assert_contract_dir() {
  local dir="$1"
  local expected_owner="$2"
  local label="$3"

  if [[ ! -d "$dir" ]]; then
    mal "$label no existe"
    return
  fi

  local owner group mode acl
  owner="$(stat -c '%U' "$dir")"
  group="$(stat -c '%G' "$dir")"
  mode="$(stat -c '%a' "$dir")"
  acl="$(getfacl -p "$dir" 2>/dev/null)"

  if [[ "$owner" == "$expected_owner" && "$group" == "wheel" && "$mode" == "2770" ]] \
    && grep -qx 'group:wheel:rwx' <<<"$acl" \
    && grep -qx 'mask::rwx' <<<"$acl" \
    && grep -qx 'default:group:wheel:rwx' <<<"$acl" \
    && grep -qx 'default:mask::rwx' <<<"$acl"; then
    ok "$label ($owner:$group $mode + ACL g:wheel)"
  else
    mal "$label esperaba $expected_owner:wheel 2770 + ACL g:wheel (actual: $owner:$group $mode)"
  fi
}

run_chezmoi() {
  env \
    PATH="$sandbox_bin:$PATH" \
    HOME="$sandbox_home" \
    HAKU_SYSTEM_ROOT="$sandbox_root" \
    BUILD_USER="$EXPECTED_OPT_SRC_OWNER" \
    chezmoi apply \
      --source "$REPO_ROOT" \
      --destination "$sandbox_home" \
      --persistent-state "$tmp_dir/chezmoi-state.boltdb" \
      --no-tty \
      --force
}

# 1. Aplicar chezmoi por primera vez.
if run_chezmoi; then
  ok "chezmoi apply completó"
else
  mal "chezmoi apply falló"
fi

# 2. Confirmar instalación de los dos dúos (shared_dir >= v0.3.2 y synchub).
installed_shared_dir="$("$sandbox_bin/pacman" -Q shared_dir 2>/dev/null || true)"
installed_shared_dir_ver="$(awk '{print $2}' <<<"$installed_shared_dir")"
if [[ -n "$installed_shared_dir_ver" ]] \
  && [[ "$(vercmp "$installed_shared_dir_ver" "0.3.2")" -ge 0 ]] \
  && [[ -x "$sandbox_root/usr/bin/shared_dir" ]]; then
  ok "dúo shared_dir instalado en >= v0.3.2 ($installed_shared_dir)"
else
  mal "dúo shared_dir no quedó en >= v0.3.2 (actual: ${installed_shared_dir:-ausente})"
fi

installed_synchub="$("$sandbox_bin/pacman" -Q synchub 2>/dev/null || true)"
if [[ -n "$installed_synchub" && -x "$sandbox_root/usr/bin/synchub" && -f "$sandbox_root/usr/lib/systemd/system/rclone-gdrive-mount.service" ]]; then
  ok "dúo synchub instalado ($installed_synchub)"
else
  mal "dúo synchub no quedó instalado (actual: ${installed_synchub:-ausente})"
fi

# 3. Confirmar todas las carpetas del slice con el contrato (y /opt/src con su dueño).
root_wheel_dirs=(
  /z
  /z/nvims
  /z/wallpaper-collection
  /z/android-projects
  /z-home-repos
  /zt
  /z-drive
  /z-drive/tries
  /z-drive/vaughan
  /z-drive/idalia
  /z-drive/uploads-gracie
  /z-drive/boveda
  /z-drive/cloud
  /opt/android-sdk
  /z/pixel-art
  /z/kaku-board
  /z/kaku-board-sync
  /z/vaults
  /z/appimages
  /z/sincronizacion-backup
  /z/haku-subq-setup
  /z/repos
  /z/bare
  /z/PJ-NIRI-rf-omarchy-workstation
  /z/wallpaper-collection/favorites
  /z-home-repos/.bare
  /z-home-repos/repos
  /zt/.tmp
  /zt/subq-setup
  /zt/yt-downloads
  /z/pj-omarchy
  /z/wallpaper-collection/video_originals
  /z-drive/.sync-state
  /z-drive/replica-demo
)

for rel in "${root_wheel_dirs[@]}"; do
  assert_contract_dir "${sandbox_root}${rel}" "root" "$rel"
done

assert_contract_dir "${sandbox_root}/opt/src" "$EXPECTED_OPT_SRC_OWNER" "/opt/src"

# 4. Confirmar exclusiones intactas.
for f in "${excluded_files[@]}"; do
  rel="${f#"$sandbox_root"}"
  mode="$(stat -c '%a' "$f")"
  if [[ "$mode" == "600" ]] && ! getfacl -p "$f" 2>/dev/null | grep -q '^group:wheel:'; then
    ok "exclusión respetada: $rel"
  else
    mal "exclusión alterada: $rel (modo $mode)"
  fi
done

# 5. Confirmar enlaces de rclone en home y /etc/skel.
assert_symlink() {
  local link_path="$1"
  local expected_target="$2"
  local label="$3"
  if [[ -L "$link_path" && "$(readlink "$link_path")" == "$expected_target" ]]; then
    ok "enlace $label -> $expected_target"
  else
    mal "falta enlace $label -> $expected_target"
  fi
}

assert_symlink "$sandbox_home/.config/rclone/rclone.conf" "/etc/rclone/rclone.conf" "~/.config/rclone/rclone.conf"
assert_symlink "$sandbox_root/etc/skel/.config/rclone/rclone.conf" "/etc/rclone/rclone.conf" "/etc/skel/.config/rclone/rclone.conf"

# 6. Confirmar que rclone-gdrive-mount.service se habilitó y arrancó después de crear /z-drive/cloud.
if [[ -f "$sandbox_log/systemctl.log" ]] \
  && grep -q 'args=enable --now rclone-gdrive-mount.service cloud_existed=yes cloud_mode=2770' "$sandbox_log/systemctl.log"; then
  ok "rclone-gdrive-mount.service habilitado y arrancado después de crear /z-drive/cloud"
else
  mal "rclone-gdrive-mount.service no arrancó después de existir /z-drive/cloud"
fi

# 6b. Confirmar que los watchers, timers y unidades del dúo quedan habilitados y
# arrancados después de crear y reparar las carpetas.
watcher_units=(
  z-perms
  z-drive-perms
  z-home-repos-perms
  zt-perms
  android-projects-perms
  android-sdk-perms
)
watcher_dirs_ready='/z=2770 /z-drive=2770 /z-home-repos=2770 /zt=2770 /z/android-projects=2770 /opt/android-sdk=2770'

if [[ -x "$sandbox_root/usr/bin/fix_shared_dir_perms.sh" ]]; then
  ok "script de reparación instalado por el dúo"
else
  mal "falta /usr/bin/fix_shared_dir_perms.sh del dúo"
fi

for unit in "${watcher_units[@]}"; do
  if [[ -x "$sandbox_root/usr/bin/${unit}_watcher.sh" \
    && -f "$sandbox_root/usr/lib/systemd/system/${unit}.service" \
    && -f "$sandbox_root/usr/lib/systemd/system/${unit}.timer" ]]; then
    ok "dúo instaló ${unit} watcher + service + timer"
  else
    mal "dúo no instaló ${unit} watcher + service + timer"
  fi

  if [[ -f "$sandbox_log/systemctl.log" ]] \
    && grep -q "args=enable --now ${unit}.service ${unit}.timer " "$sandbox_log/systemctl.log" \
    && grep "args=enable --now ${unit}.service ${unit}.timer " "$sandbox_log/systemctl.log" \
      | grep -q "$watcher_dirs_ready"; then
    ok "${unit}.service y ${unit}.timer habilitados y arrancados después de crear y reparar las carpetas"
  else
    mal "${unit}.service y ${unit}.timer no quedaron habilitados y arrancados después de crear y reparar las carpetas"
  fi
done

# 7. Confirmar que synchub add deja el contrato con g:wheel.
if [[ -x "$sandbox_bin/synchub" ]]; then
  if env \
    PATH="$sandbox_bin:$PATH" \
    SYNCHUB_DRIVE_ROOT="$sandbox_root/z-drive" \
    SYNCHUB_CONF_DIR="$sandbox_root/etc/synchub/targets.d" \
    SYNCHUB_STATE_DIR="$sandbox_root/z-drive/.sync-state" \
    SYNCHUB_HOMES_DIR="$sandbox_root/home" \
    SYNCHUB_SKEL_DIR="$sandbox_root/etc/skel" \
    synchub add prueba-slice >/dev/null; then
    assert_contract_dir "$sandbox_root/z-drive/prueba-slice" "root" "synchub add /z-drive/prueba-slice"
  else
    mal "synchub add prueba-slice falló"
  fi
else
  mal "synchub no disponible para probar synchub add"
fi

# 8. Confirmar que chezmoi no toca puntos de montaje en /z-drive/cloud.
if [[ -d "$sandbox_root/z-drive/cloud" ]]; then
  sudo chmod 0755 "$mount_backing"
  printf 'mounted\n' | sudo tee "$mount_backing/keep.txt" >/dev/null
  sudo chmod 0600 "$mount_backing/keep.txt"
  sudo mount --bind "$mount_backing" "$sandbox_root/z-drive/cloud"
  mount_active=true

  run_chezmoi >/dev/null || mal "segunda corrida de chezmoi apply con montaje falló"

  mount_mode="$(stat -c '%a' "$sandbox_root/z-drive/cloud")"
  keep_mode="$(stat -c '%a' "$sandbox_root/z-drive/cloud/keep.txt")"
  if [[ "$mount_mode" == "755" && "$keep_mode" == "600" ]]; then
    ok "punto de montaje /z-drive/cloud no fue modificado"
  else
    mal "punto de montaje /z-drive/cloud fue modificado (dir=$mount_mode file=$keep_mode)"
  fi

  sudo umount "$sandbox_root/z-drive/cloud"
  mount_active=false
else
  mal "no se pudo probar punto de montaje porque /z-drive/cloud no existe"
fi

# 9. Confirmar que la documentación del slice nombra los repos nuevos de shared_dir.
if grep -rnq 'haku-os/aur-shared_dir-arch' "$REPO_ROOT/vault/notes" "$REPO_ROOT/docs" 2>/dev/null \
  && grep -rnq 'haku-os/aur-shared_dir\b' "$REPO_ROOT/vault/notes" "$REPO_ROOT/docs" 2>/dev/null; then
  ok "documentación nombra haku-os/aur-shared_dir y haku-os/aur-shared_dir-arch"
else
  mal "documentación del slice no nombra haku-os/aur-shared_dir y haku-os/aur-shared_dir-arch"
fi

printf 'test-chezmoi-slice: %d fallas\n' "$fallas"
[[ "$fallas" -eq 0 ]]
