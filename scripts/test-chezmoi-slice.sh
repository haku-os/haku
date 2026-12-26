#!/usr/bin/env bash
# Prueba de chezmoi del slice completo de carpetas compartidas y synchub.
# Aplica chezmoi en un entorno aislado con paquetes reales construidos con makepkg
# y valida el resultado visible en el sistema.
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXPECTED_OPT_SRC_OWNER="${BUILD_USER:-$(id -un)}"
SANDBOX_UID="$(id -u)"
SANDBOX_GID="$(id -g)"

for cmd in chezmoi makepkg bsdtar setfacl getfacl sudo mount umount mountpoint git; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    printf 'FALLA dependencia requerida no encontrada: %s\n' "$cmd" >&2
    exit 1
  fi
done

tmp_dir="$(mktemp -d)"
mount_active=false

host_skel_before="$(readlink /etc/skel/_boveda 2>/dev/null || echo __ABSENT__)"

cleanup() {
  if [[ $mount_active == true ]]; then
    sudo umount "$sandbox_root/z-drive/cloud" 2>/dev/null || true
  fi
  sudo rm -rf "$tmp_dir" 2>/dev/null || rm -rf "$tmp_dir"
}
trap cleanup EXIT

sandbox_root="$tmp_dir/root"
sandbox_home="$tmp_dir/home/tester"
sandbox_omarchy_home="$sandbox_root/home/omarchy"
sandbox_bin="$tmp_dir/bin"
sandbox_db="$tmp_dir/db"
sandbox_log="$tmp_dir/log"
mount_backing="$tmp_dir/cloud-backing"

mkdir -p \
  "$sandbox_root/etc/rclone" \
  "$sandbox_root/etc/skel" \
  "$sandbox_root/etc/synchub/targets.d" \
  "$sandbox_root/home/tester" \
  "$sandbox_omarchy_home" \
  "$sandbox_home" \
  "$sandbox_bin" \
  "$sandbox_db" \
  "$sandbox_log" \
  "$mount_backing"

# Sembrar un remoto [gdrive] en el sandbox para validar la ruta completa con arranque.
printf '[gdrive]\ntype = drive\n' > "$sandbox_root/etc/rclone/rclone.conf"

# Estado inicial del sandbox: shared_dir en v0.3.3 y synchub en 0.1.0-1 (ambos requieren upgrade).
printf 'shared_dir 0.3.3-1\nsynchub 0.1.0-1\n' > "$sandbox_db/installed"

# Wrappers del sandbox para aislar pacman, makepkg, systemctl y sudo del host.
cat > "$sandbox_bin/pacman" <<EOF
#!/usr/bin/env bash
set -Eeuo pipefail
db="$sandbox_db/installed"
case "\${1:-}" in
  -Q)
    [[ -n \${2:-} ]] || exit 0
    awk -v pkg="\$2" '\$1 == pkg { print; found=1; exit } END { exit !found }' "\$db"
    exit \$?
    ;;
  -Qi|-Si)
    # Simula paquetes de terceros ya presentes y sin pendientes en el sandbox.
    exit 0
    ;;
  -Qu)
    exit 1
    ;;
  -S)
    printf 'pacman %s\\n' "\$*" >> "$sandbox_log/pacman.log"
    exit 0
    ;;
esac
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
  pacman)
    shift
    exec "$sandbox_bin/pacman" "\$@"
    ;;
  -n)
    exit 0
    ;;
  -v)
    exit 0
    ;;
  shared_dir)
    shift
    exec /usr/bin/sudo -- env \
      PATH="$sandbox_bin:/usr/bin:/bin" \
      GIT_CONFIG_SYSTEM="$sandbox_db/gitconfig" \
      HOME="$sandbox_home" \
      "$sandbox_root/opt/shared_dir/shared_dir" "\$@"
    ;;
  *)
    for _arg in "\$@"; do
      if [[ "\$_arg" == *"$sandbox_root"* ]]; then
        exec /usr/bin/sudo "\$@"
      fi
    done
    printf 'sandbox sudo blocked: %s\\n' "\$*" >&2
    exit 0
    ;;
esac
EOF

cat > "$sandbox_bin/getent" <<EOF
#!/usr/bin/env bash
set -Eeuo pipefail
if [[ \${1:-} == group && \${2:-} == wheel ]]; then
  printf 'wheel:x:10:tester,omarchy\\n'
  exit 0
fi
if [[ \${1:-} == passwd && \${2:-} == tester ]]; then
  printf 'tester:x:%s:%s:Tester:%s:/bin/bash\\n' "$SANDBOX_UID" "$SANDBOX_GID" "$sandbox_home"
  exit 0
fi
if [[ \${1:-} == passwd && \${2:-} == omarchy ]]; then
  printf 'omarchy:x:1001:1001:Omarchy:%s:/bin/bash\\n' "$sandbox_omarchy_home"
  exit 0
fi
exec /usr/bin/getent "\$@"
EOF

cat > "$sandbox_bin/git" <<EOF
#!/usr/bin/env bash
set -Eeuo pipefail
printf 'git %s\\n' "\$*" >> "$sandbox_log/git.log"

for arg in "\$@"; do
  case "\$arg" in
    *aur-shared_dir-arch*|*aur-synchub-arch*|*aur-google-dev-arch*)
      exec /usr/bin/git "\$@"
      ;;
  esac
done

workdir=""
if [[ \${1:-} == -C ]]; then
  workdir="\$2"
  shift 2
fi

if [[ \${1:-} == clone ]]; then
  dest="\${*: -1}"
  url=""
  for arg in "\$@"; do
    case \$arg in
      https://*|git@*|ssh://*) url=\$arg ;;
    esac
  done
  mkdir -p "\$dest/.git"
  printf '%s\\n' "\$url" > "\$dest/.git/remote-url"
  exit 0
fi

if [[ \${1:-} == config ]]; then
  rewritten=()
  shift
  for arg in "\$@"; do
    if [[ \$arg == --system ]]; then
      rewritten+=(--file "$sandbox_db/gitconfig")
    else
      rewritten+=("\$arg")
    fi
  done
  mkdir -p "$(dirname "$sandbox_db/gitconfig")"
  touch "$sandbox_db/gitconfig"
  exec /usr/bin/git config "\${rewritten[@]}"
fi

if [[ \${1:-} == remote ]]; then
  exit 0
fi

if [[ -n \$workdir ]]; then
  exec /usr/bin/git -C "\$workdir" "\$@"
fi
exec /usr/bin/git "\$@"
EOF

cat > "$sandbox_bin/google-dev-setup" <<EOF
#!/usr/bin/env bash
printf 'google-dev-setup %s\\n' "\$*" >> "$sandbox_log/google-dev.log"
EOF

: > "$sandbox_log/git.log"
: > "$sandbox_log/google-dev.log"
touch "$sandbox_db/gitconfig"

chmod +x "$sandbox_bin/pacman" "$sandbox_bin/makepkg" "$sandbox_bin/systemctl" "$sandbox_bin/sudo" "$sandbox_bin/getent" "$sandbox_bin/git" "$sandbox_bin/google-dev-setup"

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

# Sembrar ocupantes en rutas de enlace: directorio vacío, directorio con
# contenido y archivo que no es enlace. omarchy es miembro de wheel.
mkdir -p \
  "$sandbox_home/_boveda" \
  "$sandbox_root/etc/skel/_boveda" \
  "$sandbox_omarchy_home/_boveda" \
  "$sandbox_omarchy_home/Cloud"
printf 'keep-me\n' > "$sandbox_omarchy_home/Cloud/note.txt"
printf 'not-a-link\n' > "$sandbox_omarchy_home/Vaughan"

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
    HAKU_VERBOSE=1 \
    BUILD_USER="$EXPECTED_OPT_SRC_OWNER" \
    chezmoi apply \
      --source "$REPO_ROOT" \
      --destination "$sandbox_home" \
      --persistent-state "$tmp_dir/chezmoi-state.boltdb" \
      --no-tty \
      --force
}

# 1. Aplicar chezmoi por primera vez.
if run_chezmoi | tee "$sandbox_log/chezmoi-apply.log"; then
  ok "chezmoi apply completó"
else
  mal "chezmoi apply falló"
fi

# 2. Confirmar instalación de los dos dúos (shared_dir >= v0.3.6 y synchub >= 0.1.0-3).
installed_shared_dir="$("$sandbox_bin/pacman" -Q shared_dir 2>/dev/null || true)"
installed_shared_dir_ver="$(awk '{print $2}' <<<"$installed_shared_dir")"
if [[ -n "$installed_shared_dir_ver" ]] \
  && [[ "$(vercmp "$installed_shared_dir_ver" "0.3.6")" -ge 0 ]] \
  && [[ -x "$sandbox_root/usr/bin/shared_dir" ]]; then
  ok "dúo shared_dir instalado en >= v0.3.6 ($installed_shared_dir)"
else
  mal "dúo shared_dir no quedó en >= v0.3.6 (actual: ${installed_shared_dir:-ausente})"
fi

installed_synchub="$("$sandbox_bin/pacman" -Q synchub 2>/dev/null || true)"
installed_synchub_ver="$(awk '{print $2}' <<<"$installed_synchub")"
if [[ -n "$installed_synchub_ver" ]] \
  && [[ "$(vercmp "$installed_synchub_ver" "0.2.1-1")" -ge 0 ]] \
  && [[ -x "$sandbox_root/usr/bin/synchub" \
    && -f "$sandbox_root/etc/synchub/targets.d/vaughan.conf" \
    && -f "$sandbox_root/usr/lib/systemd/system/synchub-watch@.service" \
    && -f "$sandbox_root/usr/lib/systemd/system/rclone-gdrive-mount.service" ]]; then
  ok "dúo synchub instalado en >= 0.2.1-1 ($installed_synchub)"
else
  mal "dúo synchub no quedó en >= 0.2.1-1 (actual: ${installed_synchub:-ausente})"
fi

# 2b. Confirmar estructura declarativa de chezmoi y que no toca /etc/skel desde scripts.
if [[ -f "$REPO_ROOT/dotfiles/.chezmoidata/duos.yaml" \
  && -f "$REPO_ROOT/dotfiles/.chezmoidata/storage.yaml" \
  && -f "$REPO_ROOT/dotfiles/.chezmoitemplates/haku-lib.sh" ]] \
  && ! compgen -G "$REPO_ROOT/dotfiles/run_after_*.sh" >/dev/null \
  && ! grep -rnq '/etc/skel' "$REPO_ROOT/dotfiles/.chezmoiscripts" 2>/dev/null; then
  ok "estructura declarativa .chezmoidata/.chezmoitemplates/.chezmoiscripts sin escritura en /etc/skel"
else
  mal "estructura declarativa incompleta o todavía hay scripts heredados/escritura en /etc/skel"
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

# 6a. Confirmar que sin remoto [gdrive] en rclone.conf, el script de montaje
# habilita el servicio sin --now y termina en 0 (máquina limpia).
sudo cp "$sandbox_root/etc/rclone/rclone.conf" "$tmp_dir/rclone.conf.bak"
sudo truncate -s 0 "$sandbox_root/etc/rclone/rclone.conf"
rendered_rclone_script="$tmp_dir/30-enable-rclone-mount.sh"
chezmoi --source "$REPO_ROOT" execute-template \
  < "$REPO_ROOT/dotfiles/.chezmoiscripts/10-storage/run_onchange_after_30-enable-rclone-mount.sh.tmpl" \
  > "$rendered_rclone_script"
if env PATH="$sandbox_bin:$PATH" HOME="$sandbox_home" HAKU_SYSTEM_ROOT="$sandbox_root" \
  bash "$rendered_rclone_script" >/dev/null \
  && grep -q 'args=enable rclone-gdrive-mount.service cloud_existed=yes cloud_mode=2770' "$sandbox_log/systemctl.log"; then
  ok "sin remoto [gdrive], rclone-gdrive-mount.service se habilita sin --now y no falla"
else
  mal "sin remoto [gdrive], 30-enable-rclone-mount.sh no habilitó limpiamente sin --now"
fi
sudo mv "$tmp_dir/rclone.conf.bak" "$sandbox_root/etc/rclone/rclone.conf"

# 6a-bis. Confirmar que synchub.yaml habilita sus 7 unidades con --now si hay [gdrive]
# y sin --now cuando falta [gdrive] (máquina limpia).
expected_synchub_args='enable --now synchub-btrfs-attach.service synchub@boveda.timer synchub@idalia.timer synchub@tries.timer synchub@uploads-gracie.timer synchub@vaughan.timer synchub-watch@tries.service'
if [[ -f "$sandbox_log/systemctl.log" ]] \
  && grep -Fq "args=${expected_synchub_args} " "$sandbox_log/systemctl.log"; then
  ok "synchub.yaml habilitó y arrancó las 7 unidades cuando existe [gdrive]"
else
  mal "synchub.yaml no habilitó y arrancó las 7 unidades esperadas"
fi

sudo cp "$sandbox_root/etc/rclone/rclone.conf" "$tmp_dir/rclone.conf.bak"
sudo truncate -s 0 "$sandbox_root/etc/rclone/rclone.conf"
rendered_synchub_script="$tmp_dir/35-enable-synchub.sh"
chezmoi --source "$REPO_ROOT" execute-template \
  < "$REPO_ROOT/dotfiles/.chezmoiscripts/10-storage/run_onchange_after_35-enable-synchub.sh.tmpl" \
  > "$rendered_synchub_script"
if env PATH="$sandbox_bin:$PATH" HOME="$sandbox_home" HAKU_SYSTEM_ROOT="$sandbox_root" \
  bash "$rendered_synchub_script" >/dev/null \
  && grep -Fq "args=${expected_synchub_args/enable --now /enable } " "$sandbox_log/systemctl.log"; then
  ok "sin remoto [gdrive], synchub.yaml habilita las 7 unidades sin --now y no falla"
else
  mal "sin remoto [gdrive], 35-enable-synchub.sh no habilitó limpiamente sin --now"
fi
sudo mv "$tmp_dir/rclone.conf.bak" "$sandbox_root/etc/rclone/rclone.conf"

# 6a-ter. Confirmar synchub status --json lista los 5 objetivos y all --dry-run no falla.
if [[ -x "$sandbox_bin/synchub" ]]; then
  synchub_json="$(SYNCHUB_CONF_DIR="$sandbox_root/etc/synchub/targets.d" \
    SYNCHUB_STATE_DIR="$sandbox_root/z-drive/.sync-state" \
    SYNCHUB_DRIVE_ROOT="$sandbox_root/z-drive" \
    "$sandbox_bin/synchub" status --json)"
  if python3 -c 'import json,sys; d=json.loads(sys.argv[1]); names={t["name"] for t in d["targets"]}; assert {"boveda","idalia","tries","uploads-gracie","vaughan"}.issubset(names)' "$synchub_json"; then
    ok "synchub status --json devuelve los 5 objetivos incluyendo vaughan"
  else
    mal "synchub status --json no devolvió los 5 objetivos esperados"
  fi
  if SYNCHUB_CONF_DIR="$sandbox_root/etc/synchub/targets.d" \
    SYNCHUB_STATE_DIR="$sandbox_root/z-drive/.sync-state" \
    SYNCHUB_DRIVE_ROOT="$sandbox_root/z-drive" \
    "$sandbox_bin/synchub" all --dry-run </dev/null >/dev/null 2>&1; then
    ok "synchub all --dry-run ejecuta limpio en sandbox"
  else
    mal "synchub all --dry-run falló en sandbox"
  fi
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
    if [[ -e "$sandbox_root/home/tester/prueba-slice" || -L "$sandbox_root/home/tester/prueba-slice" \
      || -e "$sandbox_root/etc/skel/prueba-slice" || -L "$sandbox_root/etc/skel/prueba-slice" ]]; then
      mal "synchub add prueba-slice no debe crear enlaces en homes ni /etc/skel"
    else
      ok "synchub add prueba-slice dejó de enlazar homes y /etc/skel"
    fi
  else
    mal "synchub add prueba-slice falló"
  fi
else
  mal "synchub no disponible para probar synchub add"
fi

# 7b. Confirmar que una segunda corrida sin cambios en .chezmoidata es no-op (run_onchange_).
systemctl_before_noop="$(wc -l < "$sandbox_log/systemctl.log")"
if run_chezmoi >/dev/null \
  && [[ "$(wc -l < "$sandbox_log/systemctl.log")" -eq "$systemctl_before_noop" ]]; then
  ok "segunda corrida de chezmoi apply sin cambios es no-op (run_onchange_)"
else
  mal "segunda corrida de chezmoi apply re-ejecutó scripts innecesariamente"
fi

# 8. Confirmar que al re-converger chezmoi no toca puntos de montaje en /z-drive/cloud.
if [[ -d "$sandbox_root/z-drive/cloud" ]]; then
  sudo chmod 0755 "$mount_backing"
  printf 'mounted\n' | sudo tee "$mount_backing/keep.txt" >/dev/null
  sudo chmod 0600 "$mount_backing/keep.txt"
  sudo mount --bind "$mount_backing" "$sandbox_root/z-drive/cloud"
  mount_active=true

  chezmoi state delete-bucket \
    --persistent-state "$tmp_dir/chezmoi-state.boltdb" \
    --bucket=entryState >/dev/null
  systemctl_before_reconverge="$(wc -l < "$sandbox_log/systemctl.log")"
  run_chezmoi >/dev/null || mal "re-convergencia de chezmoi apply con montaje falló"

  mount_mode="$(stat -c '%a' "$sandbox_root/z-drive/cloud")"
  keep_mode="$(stat -c '%a' "$sandbox_root/z-drive/cloud/keep.txt")"
  if [[ "$mount_mode" == "755" && "$keep_mode" == "600" ]] \
    && [[ "$(wc -l < "$sandbox_log/systemctl.log")" -gt "$systemctl_before_reconverge" ]]; then
    ok "re-convergencia con montaje /z-drive/cloud preservó el punto de montaje intacto"
  else
    mal "punto de montaje /z-drive/cloud fue modificado o no re-convergió (dir=$mount_mode file=$keep_mode)"
  fi

  sudo umount "$sandbox_root/z-drive/cloud"
  mount_active=false
else
  mal "no se pudo probar punto de montaje porque /z-drive/cloud no existe"
fi

# 9. Confirmar clones del slice y entrega de enlaces, wrappers, Android,
# safe.directory y papelera XDG (shared_dir >= 0.3.3).
declare -A slice_clone_remotes=(
  [/z/rf-dotfiles]=https://github.com/robert-flo/rf-dotfiles.git
  [/z/wallpaper-collection]=https://github.com/robert-flo/wallpaper-collection.git
  [/z/pj-omarchy]=https://github.com/robert-flo/pj-omarchy.git
  [/z/nyxuri]=https://github.com/robert-flo/PJ-NIRI-fo-nyxuri.git
  [/z/nyxuri-upstream]=https://github.com/ech678/Nyxuri.git
  [/z/nvims/rvim]=https://github.com/robert-flo/rvim.git
  [/z/nvims/dotfiles-craftzdog]=https://github.com/robert-flo/dotfiles-craftzdog.git
  [/z/nvims/nvim2k]=https://github.com/2KAbhishek/nvim2k.git
)
for rel in "${!slice_clone_remotes[@]}"; do
  dest="$sandbox_root$rel"
  remote_file="$dest/.git/remote-url"
  if [[ -d "$dest/.git" ]] \
    && grep -Fq "${slice_clone_remotes[$rel]}" "$sandbox_log/git.log" \
    && [[ -f $remote_file && "$(cat "$remote_file")" == "${slice_clone_remotes[$rel]}" ]]; then
    ok "clon del slice $rel"
  else
    mal "falta clon del slice $rel desde ${slice_clone_remotes[$rel]}"
  fi
done
if grep -Fq 'clone -b personal https://github.com/robert-flo/PJ-NIRI-fo-nyxuri.git' "$sandbox_log/git.log" \
  && grep -Fq 'clone -b personal https://github.com/robert-flo/dotfiles-craftzdog.git' "$sandbox_log/git.log"; then
  ok "clones del slice usaron ramas personal en nyxuri y craftzdog"
else
  mal "el slice no clonó las ramas personal de nyxuri y craftzdog"
fi

assert_home_and_skel_link() {
  local rel="$1"
  local target="$2"
  local label="$3"
  assert_symlink "$sandbox_home/$rel" "$target" "~/$label"
  assert_symlink "$sandbox_root/etc/skel/$rel" "$target" "sandbox /etc/skel/$label"
}

assert_home_and_skel_link "_boveda" "$sandbox_root/z-drive/boveda" "_boveda"
assert_home_and_skel_link "Cloud" "$sandbox_root/z-drive/cloud" "Cloud"
assert_home_and_skel_link "Idalia" "$sandbox_root/z-drive/idalia" "Idalia"
assert_home_and_skel_link "Uploads-Gracie" "$sandbox_root/z-drive/uploads-gracie" "Uploads-Gracie"
assert_home_and_skel_link "Vaughan" "$sandbox_root/z-drive/vaughan" "Vaughan"
assert_home_and_skel_link "Work/tries" "$sandbox_root/z-drive/tries" "Work/tries"
assert_symlink "$sandbox_omarchy_home/_boveda" "$sandbox_root/z-drive/boveda" "omarchy ~/_boveda"
assert_symlink "$sandbox_omarchy_home/Idalia" "$sandbox_root/z-drive/idalia" "omarchy ~/Idalia"
assert_symlink "$sandbox_omarchy_home/Work/tries" "$sandbox_root/z-drive/tries" "omarchy ~/Work/tries"
if [[ -d "$sandbox_omarchy_home/Cloud" && ! -L "$sandbox_omarchy_home/Cloud" ]] \
  && [[ "$(cat "$sandbox_omarchy_home/Cloud/note.txt")" == "keep-me" ]]; then
  ok "directorio no vacío de omarchy ~/Cloud no se pisó"
else
  mal "se pisó el directorio no vacío de omarchy ~/Cloud"
fi
if grep -Fq "Not replacing existing path $sandbox_omarchy_home/Cloud with a symlink." \
  "$sandbox_log/chezmoi-apply.log"; then
  ok "aviso al no reemplazar omarchy ~/Cloud"
else
  mal "faltó aviso al no reemplazar omarchy ~/Cloud"
fi
if [[ -f "$sandbox_omarchy_home/Vaughan" && ! -L "$sandbox_omarchy_home/Vaughan" ]] \
  && [[ "$(cat "$sandbox_omarchy_home/Vaughan")" == "not-a-link" ]]; then
  ok "archivo que no es enlace de omarchy ~/Vaughan no se pisó"
else
  mal "se pisó el archivo que no es enlace de omarchy ~/Vaughan"
fi
if grep -Fq "Not replacing existing path $sandbox_omarchy_home/Vaughan with a symlink." \
  "$sandbox_log/chezmoi-apply.log"; then
  ok "aviso al no reemplazar omarchy ~/Vaughan"
else
  mal "faltó aviso al no reemplazar omarchy ~/Vaughan"
fi
assert_home_and_skel_link "Android/Sdk" "$sandbox_root/opt/android-sdk" "Android/Sdk"
assert_home_and_skel_link ".local/share/clavis/wallpapers/video" \
  "$sandbox_root/z/wallpaper-collection/video" "clavis wallpapers/video"
assert_home_and_skel_link "Pictures/Wallpapers/collection" \
  "$sandbox_root/z/wallpaper-collection" "Pictures/Wallpapers/collection"
assert_home_and_skel_link "Pictures/Wallpapers/video" \
  "$sandbox_root/z/wallpaper-collection/video" "Pictures/Wallpapers/video"
assert_home_and_skel_link ".config/noctalia/wallpapers" \
  "$sandbox_root/z/wallpaper-collection" "noctalia/wallpapers"
assert_symlink "$sandbox_root/z/fo-omarchy" "$sandbox_root/z/pj-omarchy/fo-omarchy" "/z/fo-omarchy"
assert_symlink "$sandbox_root/z/fork-docs" "$sandbox_root/z/pj-omarchy/rf-fork-docs" "/z/fork-docs"
assert_symlink "$sandbox_root/z/nvims/nvim" "$sandbox_root/z/nvims/rvim" "/z/nvims/nvim"
assert_symlink "$sandbox_root/z/nvims/2kvim" "$sandbox_root/z/nvims/nvim2k" "/z/nvims/2kvim"
assert_symlink "$sandbox_root/z/nvims/cvim" \
  "$sandbox_root/z/nvims/dotfiles-craftzdog/dot_config/nvim" "/z/nvims/cvim"

host_skel_after="$(readlink /etc/skel/_boveda 2>/dev/null || echo __ABSENT__)"
if [[ "$host_skel_after" == "$host_skel_before" ]]; then
  ok "sandbox --root no tocó /etc/skel del host ($host_skel_after)"
else
  mal "sandbox --root contaminó /etc/skel/_boveda del host ($host_skel_before -> $host_skel_after)"
fi

for wrapper in nvim rvim cvim 2kvim craftvim; do
  if [[ -x "$sandbox_root/usr/local/bin/$wrapper" ]] \
    && grep -Fq 'XDG_CONFIG_DIRS="/z/nvims:' "$sandbox_root/usr/local/bin/$wrapper"; then
    ok "wrapper $wrapper entregado en sandbox /usr/local/bin"
  else
    mal "falta wrapper $wrapper con XDG_CONFIG_DIRS=/z/nvims en sandbox"
  fi
done

if [[ -f "$sandbox_root/etc/environment.d/10-android.conf" ]] \
  && grep -Fq 'ANDROID_HOME=/opt/android-sdk' "$sandbox_root/etc/environment.d/10-android.conf" \
  && grep -Fq 'ANDROID_PROJECTS_DIR=/z/android-projects' "$sandbox_root/etc/environment.d/10-android.conf" \
  && [[ -f "$sandbox_root/etc/profile.d/android.sh" ]] \
  && grep -Fq 'ANDROID_HOME="/opt/android-sdk"' "$sandbox_root/etc/profile.d/android.sh" \
  && grep -Fq 'ANDROID_PROJECTS_DIR="/z/android-projects"' "$sandbox_root/etc/profile.d/android.sh" \
  && [[ -f "$sandbox_root/etc/fish/conf.d/android.fish" ]] \
  && grep -Fq 'ANDROID_HOME' "$sandbox_root/etc/fish/conf.d/android.fish" \
  && grep -Fq 'ANDROID_PROJECTS_DIR' "$sandbox_root/etc/fish/conf.d/android.fish"; then
  ok "variables de Android entregadas en sandbox"
else
  mal "faltan variables de Android en environment.d/profile.d/fish del sandbox"
fi

gitconfig="$sandbox_db/gitconfig"
safe_dirs="$(/usr/bin/git config --file "$gitconfig" --get-all safe.directory 2>/dev/null || true)"
for safe_path in /z '/z/*' /z-drive '/z-drive/*' /zt '/zt/*' \
  /z-home-repos '/z-home-repos/*' /opt/android-sdk '/opt/android-sdk/*' \
  /z/android-projects '/z/android-projects/*' /opt/src '/opt/src/*'; do
  if grep -Fxq "$sandbox_root$safe_path" <<<"$safe_dirs"; then
    ok "safe.directory $safe_path"
  else
    mal "falta git safe.directory para $safe_path"
  fi
done

for trash_root in /z /z-drive /zt /z-home-repos /opt/android-sdk /z/android-projects; do
  trash_dir="$sandbox_root$trash_root/.Trash"
  trash_mode="$(stat -c '%a' "$trash_dir" 2>/dev/null || true)"
  if [[ -d $trash_dir && ( $trash_mode == *770 || $trash_mode == 1777 || $trash_mode == 3770 ) ]]; then
    ok "papelera XDG $trash_root/.Trash ($trash_mode)"
  else
    mal "falta papelera XDG en $trash_root/.Trash (modo ${trash_mode:-ausente})"
  fi
done

if sudo test -d "$sandbox_root/.Trash-${SANDBOX_UID}/files" \
  && sudo test -d "$sandbox_root/.Trash-${SANDBOX_UID}/info" \
  && [[ "$(sudo stat -c '%a' "$sandbox_root/.Trash-${SANDBOX_UID}")" == "700" ]] \
  && [[ "$(sudo stat -c '%u:%g' "$sandbox_root/.Trash-${SANDBOX_UID}")" == "${SANDBOX_UID}:${SANDBOX_GID}" ]]; then
  ok "papelera XDG freedesktop por usuario .Trash-${SANDBOX_UID}/{files,info} (0700 ${SANDBOX_UID}:${SANDBOX_GID})"
else
  mal "falta papelera XDG freedesktop por usuario .Trash-${SANDBOX_UID} en el punto de montaje"
fi

for owned_rel in Work Android .config/noctalia Pictures/Wallpapers .local/share/clavis/wallpapers; do
  if [[ -d "$sandbox_home/$owned_rel" && "$(stat -c '%u:%g' "$sandbox_home/$owned_rel")" == "${SANDBOX_UID}:${SANDBOX_GID}" ]]; then
    ok "propiedad de ~/$owned_rel devuelta al usuario (${SANDBOX_UID}:${SANDBOX_GID})"
  else
    mal "~/$owned_rel quedó con propiedad incorrecta ($(stat -c '%u:%g' "$sandbox_home/$owned_rel" 2>/dev/null || echo ausente))"
  fi
done

# 10. Confirmar que la documentación del slice incluye estándar del dúo, ADR 0002, synchub (02.4) y nombres nuevos.
if grep -rnq 'haku-os/aur-shared_dir-arch' "$REPO_ROOT/vault/notes" "$REPO_ROOT/docs" 2>/dev/null \
  && grep -rnq 'haku-os/aur-shared_dir\b' "$REPO_ROOT/vault/notes" "$REPO_ROOT/docs" 2>/dev/null; then
  ok "documentación nombra haku-os/aur-shared_dir y haku-os/aur-shared_dir-arch"
else
  mal "documentación del slice no nombra haku-os/aur-shared_dir y haku-os/aur-shared_dir-arch"
fi

if [[ -f "$REPO_ROOT/docs/adr/0002-arbol-de-decision-y-estandar-duo-repositorios.md" \
  && -f "$REPO_ROOT/vault/notes/Estandar de duo de repositorios.md" ]] \
  && ! grep -rnq 'pj-domina-rf-shared_dir' "$REPO_ROOT/vault/notes" "$REPO_ROOT/docs" 2>/dev/null; then
  ok "estándar del dúo y ADR 0002 presentes en haku sin nombres viejos"
else
  mal "falta estándar del dúo/ADR 0002 o quedan referencias a pj-domina-rf-shared_dir"
fi

if grep -Fq 'targets.d' "$REPO_ROOT/vault/notes/Carpetas compartidas y synchub.md" \
  && grep -Fq 'synchub status' "$REPO_ROOT/vault/notes/Carpetas compartidas y synchub.md" \
  && grep -Fq 'GFS' "$REPO_ROOT/vault/notes/Carpetas compartidas y synchub.md" \
  && grep -Fq '99-almacen-btrfs.rules' "$REPO_ROOT/vault/notes/Carpetas compartidas y synchub.md"; then
  ok "documentación operativa de synchub (targets.d, CLI, GFS y udev) presente en haku"
else
  mal "documentación operativa de synchub incompleta en haku"
fi

# 11. Confirmar que workstation, rf-dotfiles y kaku ya no crean /z*.
# Árboles: env WORKSTATION_ROOT / RF_DOTFILES_ROOT / KAKU_BOARD_DATA_ROOT, o hermanos del clone.
haku_parent="$(cd "$REPO_ROOT/.." && pwd)"
WORKSTATION_ROOT="${WORKSTATION_ROOT:-$haku_parent/PJ-NIRI-rf-omarchy-workstation}"
RF_DOTFILES_ROOT="${RF_DOTFILES_ROOT:-$haku_parent/rf-dotfiles}"
KAKU_BOARD_DATA_ROOT="${KAKU_BOARD_DATA_ROOT:-$haku_parent/kaku-board-data}"

assert_path_absent() {
  local root="$1"
  local rel="$2"
  if [[ -e "$root/$rel" || -L "$root/$rel" ]]; then
    mal "sigue presente $rel"
  else
    ok "ausente $rel"
  fi
}

assert_grep_absent() {
  local file="$1"
  local pattern="$2"
  local label="$3"
  local grep_mode="${4:--F}"
  if [[ ! -e "$file" ]]; then
    ok "sin '$label' (archivo ausente)"
    return
  fi
  if grep "$grep_mode" -q -- "$pattern" "$file"; then
    mal "sigue '$label' en ${file##*/}"
  else
    ok "sin '$label' en ${file##*/}"
  fi
}

# Falla si falta el archivo: no marcar OK por ausencia. No falla por clones
# de hijos dentro de un /z/pj-omarchy que ya existe (destino $WORKSPACE_DIR/$r_dir).
assert_onboard_no_meta_clone() {
  local onboard="$1"
  if [[ ! -e "$onboard" ]]; then
    mal "falta onboard-machine.sh; no se aserta el retiro del clone de /z/pj-omarchy"
    return
  fi
  ok "existe onboard-machine.sh"
  if grep -E -q '(^|[[:space:]])META_REPO_URL=' "$onboard" \
    || grep -F -q '$META_REPO_URL' "$onboard"; then
    mal "sigue META_REPO_URL usado para clonar el meta-repo en onboard-machine.sh"
  else
    ok "sin META_REPO_URL para clonar el meta-repo en onboard-machine.sh"
  fi
  if grep -E -q 'git[[:space:]]+clone\b.*(["'\''])\$WORKSPACE_DIR\1' "$onboard" \
    || grep -E -q 'git[[:space:]]+clone\b.*/z/pj-omarchy(["'\'']|[[:space:]]|$)' "$onboard"; then
    mal "sigue git clone del meta-repo a /z/pj-omarchy en onboard-machine.sh"
  else
    ok "sin git clone del meta-repo a /z/pj-omarchy en onboard-machine.sh"
  fi
}

# Falla si falta el archivo: no marcar OK por ausencia. Falla si vuelve
# mkdir que crea /z-drive/.sync-state. No falla por mkdir de $LOCAL_DEST,
# $LOCAL_SNAPSHOTS o ${LOCAL_MOUNT}/idalia.
assert_sync_no_state_dir_mkdir() {
  local file="$1"
  local rel="$2"
  if [[ ! -e "$file" ]]; then
    mal "falta $rel; no se aserta el retiro de mkdir de /z-drive/.sync-state"
    return
  fi
  ok "existe $rel"
  if grep -F -q 'mkdir -p "$STATE_DIR"' "$file"; then
    mal "sigue mkdir -p \"\$STATE_DIR\" en $rel"
  else
    ok "sin mkdir -p \"\$STATE_DIR\" en $rel"
  fi
  if grep -F -q 'mkdir -p "$(dirname "$LOG_FILE")"' "$file"; then
    mal "sigue mkdir -p \"\$(dirname \"\$LOG_FILE\")\" en $rel"
  else
    ok "sin mkdir -p \"\$(dirname \"\$LOG_FILE\")\" en $rel"
  fi
  if grep -F -q 'mkdir -p "$(dirname "$DELETIONS_LOG")"' "$file"; then
    mal "sigue mkdir -p \"\$(dirname \"\$DELETIONS_LOG\")\" en $rel"
  else
    ok "sin mkdir -p \"\$(dirname \"\$DELETIONS_LOG\")\" en $rel"
  fi
}

if [[ ! -d "$WORKSTATION_ROOT" ]]; then
  mal "falta árbol workstation en $WORKSTATION_ROOT"
else
  ok "árbol workstation en $WORKSTATION_ROOT"
  for rel in \
    'scripts/android-stack/pj-domina-rf-shared_dir' \
    'scripts/synchub' \
    'scripts/sync-stack/systemd/rclone-gdrive-mount.service' \
    'assets/system/usr/local/bin/synchub' \
    'assets/system/usr/local/bin/fix_shared_dir_perms.sh' \
    'assets/system/usr/local/bin/z-perms_watcher.sh' \
    'assets/system/etc/systemd/system/rclone-gdrive-mount.service' \
    'assets/system/etc/udev/rules.d/99-almacen-btrfs.rules' \
    'assets/system/etc/rclone/exclusiones-sync.txt' \
    'assets/system/etc/rclone/rclone.conf' \
    'assets/system/etc/rclone/sync-idalia.conf' \
    'assets/system/etc/rclone/sync-uploads-gracie.conf' \
    'assets/system/etc/fuse.conf' \
    'assets/system/etc/environment.d/10-android.conf' \
    'assets/system/etc/environment.d/20-rclone.conf' \
    'assets/system/usr/local/bin/nvim' \
    'assets/system/usr/local/bin/rvim' \
    'assets/system/usr/local/bin/cvim' \
    'assets/system/usr/local/bin/2kvim' \
    'assets/system/usr/local/bin/craftvim' \
    'assets/system/etc/skel/_boveda' \
    'assets/system/etc/skel/Cloud' \
    'assets/system/etc/skel/Idalia' \
    'assets/system/etc/skel/Uploads-Gracie' \
    'assets/system/etc/skel/Vaughan' \
    'assets/system/etc/skel/Work/tries' \
    'assets/system/etc/skel/Android/Sdk' \
    'assets/system/etc/skel/.config/rclone/rclone.conf' \
    'assets/system/etc/skel/.config/fish/conf.d/android.fish' \
    '02 - Almacenamiento Compartido/02.3 - Espacio Colaborativo z-drive y Sincronizacion Cloud.md' \
    '02 - Almacenamiento Compartido/02.4 - Suite Declarativa synchub y Automatizacion Udev.md' \
    'make/sync.mk' \
    'scripts/sync-stack/sync-all' \
    'scripts/sync-stack/sync-tries' \
    'scripts/sync-stack/sync-tries-watcher' \
    'scripts/sync-stack/sync-vaughan' \
    'scripts/sync-stack/sync-idalia' \
    'scripts/sync-stack/sync-uploads-gracie' \
    'scripts/sync-stack/sync-status' \
    'scripts/sync-stack/instalar.sh' \
    'scripts/sync-stack/exclusiones.txt' \
    'scripts/sync-stack/upload-moved-gdrive' \
    'scripts/sync-stack/upload-moved-shutdown-supervisor' \
    'scripts/sync-stack/watch-moved' \
    'assets/system/usr/local/bin/sync-all' \
    'assets/system/usr/local/bin/sync-vaughan' \
    'assets/system/usr/local/bin/upload-moved-gdrive' \
    'assets/system/etc/systemd/system/sync-tries.timer' \
    'assets/system/etc/systemd/system/sync-vaughan.timer' \
    '07 - Referencias del Sistema/07.6 - Estandar de Duo Repositorios y Arbol de Decision (git-setup vs shared_dir).md' \
    'docs/adr/0002-arbol-de-decision-y-estandar-duo-repositorios.md'
  do
    assert_path_absent "$WORKSTATION_ROOT" "$rel"
  done

  assert_grep_absent \
    "$WORKSTATION_ROOT/scripts/omarchy-onboarding/converge-workstation.sh" \
    'SHARED_DIRS=(' \
    'SHARED_DIRS=( en converge-workstation.sh'
  assert_grep_absent \
    "$WORKSTATION_ROOT/scripts/omarchy-onboarding/converge-workstation.sh" \
    'install -d -o root -g wheel -m 2770 "/z"' \
    'install -d -o root -g wheel -m 2770 "/z" en converge'
  assert_grep_absent \
    "$WORKSTATION_ROOT/scripts/omarchy-onboarding/install-clavis.sh" \
    'for shared_dir in /z /z/wallpaper-collection' \
    'for shared_dir in /z /z/wallpaper-collection en install-clavis.sh'
  assert_grep_absent \
    "$WORKSTATION_ROOT/scripts/omarchy-onboarding/onboard-machine.sh" \
    'run mkdir -p "$ZROOT"' \
    'run mkdir -p "$ZROOT" en onboard-machine.sh'
  assert_onboard_no_meta_clone \
    "$WORKSTATION_ROOT/scripts/omarchy-onboarding/onboard-machine.sh"
  assert_grep_absent \
    "$WORKSTATION_ROOT/scripts/android-stack/install_full_stack.sh" \
    'sudo bash "$SHARED_DIR_REPO/shared_dir"' \
    'sudo bash "$SHARED_DIR_REPO/shared_dir" en install_full_stack.sh'
  assert_grep_absent \
    "$WORKSTATION_ROOT/scripts/sync-stack/instalar.sh" \
    'mkdir -p /z-drive/cloud' \
    'mkdir -p /z-drive/cloud en sync-stack/instalar.sh'
  assert_grep_absent \
    "$WORKSTATION_ROOT/scripts/sync-stack/sync-tries" \
    'mkdir -p "$SOURCE" "$VAULT_SOURCE"' \
    'mkdir -p "$SOURCE" "$VAULT_SOURCE" en scripts/sync-tries'
  assert_grep_absent \
    "$WORKSTATION_ROOT/assets/system/usr/local/bin/sync-tries" \
    'mkdir -p "$SOURCE" "$VAULT_SOURCE"' \
    'mkdir -p "$SOURCE" "$VAULT_SOURCE" en assets/sync-tries'
  for zt_file in \
    "$WORKSTATION_ROOT/scripts/omarchy-onboarding/converge-workstation.sh" \
    "$WORKSTATION_ROOT/scripts/omarchy-onboarding/install-clavis.sh" \
    "$WORKSTATION_ROOT/scripts/omarchy-onboarding/install-alexsh.sh" \
    "$WORKSTATION_ROOT/scripts/omarchy-onboarding/onboard-machine.sh" \
    "$WORKSTATION_ROOT/scripts/forkhub/forkhub" \
    "$WORKSTATION_ROOT/assets/system/usr/local/bin/forkhub"
  do
    assert_grep_absent "$zt_file" 'mkdir -p /zt' "mkdir -p /zt en ${zt_file##*/}"
  done

  # La copia instalada de forkhub debe respetar el mismo guard de /zt/.tmp que scripts/forkhub/forkhub.
  for fk_rel in 'scripts/forkhub/forkhub' 'assets/system/usr/local/bin/forkhub'; do
    fk_file="$WORKSTATION_ROOT/$fk_rel"
    if [[ ! -f "$fk_file" ]]; then
      mal "falta $fk_rel"
    elif grep -F -q 'if [[ "$candidate" == /zt/.tmp ]]; then' "$fk_file"; then
      ok "guard de /zt/.tmp presente en $fk_rel"
    else
      mal "$fk_rel todavía puede hacer mkdir -p sobre /zt/.tmp"
    fi
  done

  # converge-workstation.sh ya no clona /z/nvims ni /z/nyxuri*, ni entrega sus enlaces/wrappers/Android env.
  cw_file="$WORKSTATION_ROOT/scripts/omarchy-onboarding/converge-workstation.sh"
  if [[ ! -f "$cw_file" ]]; then
    mal "falta scripts/omarchy-onboarding/converge-workstation.sh"
  else
    assert_grep_absent "$cw_file" 'git clone https://github.com/robert-flo/rvim.git /z/nvims/rvim' 'clone de /z/nvims/rvim en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'git clone -b personal https://github.com/robert-flo/dotfiles-craftzdog.git /z/nvims/dotfiles-craftzdog' 'clone de /z/nvims/dotfiles-craftzdog en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'git clone https://github.com/2KAbhishek/nvim2k.git /z/nvims/nvim2k' 'clone de /z/nvims/nvim2k en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'ln -sfn .* /z/nvims/' 'symlinks de /z/nvims en converge-workstation.sh' -E
    assert_grep_absent "$cw_file" 'for nv_bin in nvim rvim cvim 2kvim; do' 'instalación de wrappers Neovim en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'install_sys_file "/usr/local/bin/craftvim"' 'instalación de craftvim en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'ln -sfn "$BUILD_DIR/nyxuri" /z/nyxuri' 'symlink sobre /z/nyxuri en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'ln -sfn "$BUILD_DIR/nyxuri-upstream" /z/nyxuri-upstream' 'symlink sobre /z/nyxuri-upstream en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'install_sys_file "/etc/environment.d/10-android.conf"' 'instalación de 10-android.conf en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'install_sys_file "/etc/profile.d/android.sh"' 'instalación de android.sh en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'install_sys_file "/etc/fish/conf.d/android.fish"' 'instalación de android.fish en converge-workstation.sh'
    assert_grep_absent "$cw_file" 'ln -sfn /z/wallpaper-collection' 'symlinks de wallpapers compartidos en converge-workstation.sh'
  fi

  # onboard-machine.sh ya no crea los symlinks /z/fo-omarchy ni /z/fork-docs (los entrega el dúo).
  ob_file="$WORKSTATION_ROOT/scripts/omarchy-onboarding/onboard-machine.sh"
  if [[ ! -f "$ob_file" ]]; then
    mal "falta scripts/omarchy-onboarding/onboard-machine.sh"
  else
    assert_grep_absent "$ob_file" 'run ln -sfn "$target_path" "$link_path"' 'creación de symlinks /z/fo-omarchy y /z/fork-docs en onboard-machine.sh'
  fi

  # forkhub (scripts + assets + repos.d) ya no hace chmod -R g+rwX sobre carpetas compartidas.
  for fk_perm in \
    "$WORKSTATION_ROOT/scripts/forkhub/forkhub" \
    "$WORKSTATION_ROOT/assets/system/usr/local/bin/forkhub" \
    "$WORKSTATION_ROOT/scripts/forkhub/repos.d"/*.conf \
    "$WORKSTATION_ROOT/assets/system/etc/forkhub/repos.d"/*.conf
  do
    assert_grep_absent "$fk_perm" 'chmod -R g+rwX' "chmod -R g+rwX en ${fk_perm##*/}"
  done

  assert_grep_absent "$cw_file" 'chmod -R g+rwX /opt/android-sdk' 'chmod -R g+rwX /opt/android-sdk en converge-workstation.sh'
  assert_grep_absent "$WORKSTATION_ROOT/scripts/omarchy-onboarding/install-haku.sh" 'install -d -o "$INVOKING_USER" -g wheel -m 2770 "$BUILD_DIR"' 'creación de /opt/src en install-haku.sh'
  assert_grep_absent "$WORKSTATION_ROOT/scripts/omarchy-onboarding/install-haku.sh" 'chmod -R g+rwX' 'chmod -R g+rwX en install-haku.sh'
  assert_grep_absent "$WORKSTATION_ROOT/scripts/omarchy-onboarding/install-clavis.sh" 'chmod -R g+rwX' 'chmod -R g+rwX en install-clavis.sh'
  assert_grep_absent "$WORKSTATION_ROOT/scripts/secrets/desbloquear-secretos.sh" 'ln -sfn /etc/rclone/rclone.conf' 'enlace rclone en desbloquear-secretos.sh'
  assert_grep_absent "$WORKSTATION_ROOT/assets/system/usr/local/bin/disposable-session-manager.sh" 'ln -snf /z/wallpaper-collection' 'symlink incompatible de wallpapers en disposable-session-manager.sh'
  assert_grep_absent "$WORKSTATION_ROOT/scripts/sync-stack/instalar.sh" 'sed -i .*user_allow_other' 'edición de /etc/fuse.conf en sync-stack/instalar.sh' -E
  assert_grep_absent "$WORKSTATION_ROOT/05 - Suite de Desarrollo Neovim/05.1 - Arquitectura Neovim Dual Compartida (z-nvims).md" 'omarchy:wheel' 'omarchy:wheel en 05.1'
  assert_grep_absent "$WORKSTATION_ROOT/07 - Referencias del Sistema/07.5 - Catalogo y Manual de Herramientas CLI del Playbook.md" 'omarchy:wheel' 'omarchy:wheel en 07.5'
fi

if [[ ! -d "$RF_DOTFILES_ROOT" ]]; then
  mal "falta árbol rf-dotfiles en $RF_DOTFILES_ROOT"
else
  ok "árbol rf-dotfiles en $RF_DOTFILES_ROOT"
  for dot_rel in \
    'symlink__boveda' \
    'symlink_Cloud' \
    'symlink_Idalia' \
    'symlink_Uploads-Gracie' \
    'symlink_Vaughan' \
    'dot_Work/symlink_tries' \
    'dot_Android/symlink_Sdk' \
    'dot_config/rclone/symlink_rclone.conf' \
    'run_after_00-xdg-trash.sh'
  do
    assert_path_absent "$RF_DOTFILES_ROOT" "$dot_rel"
  done
  assert_grep_absent \
    "$RF_DOTFILES_ROOT/run_onchange_after_install-repos-sync.sh.tmpl" \
    'git config --file "$cfg" --add safe.directory' \
    'safe.directory duplicado en run_onchange_after_install-repos-sync.sh.tmpl'
  assert_grep_absent \
    "$RF_DOTFILES_ROOT/run_onchange_before_01-install-packages.sh.tmpl" \
    'git clone .*wallpaper-collection' \
    'git clone .*wallpaper-collection en run_onchange_before_01-install-packages.sh.tmpl' \
    -E
  assert_grep_absent \
    "$RF_DOTFILES_ROOT/run_onchange_before_01-install-packages.sh.tmpl" \
    'mkdir -p /z/wallpaper-collection' \
    'mkdir -p /z/wallpaper-collection en run_onchange_before_01-install-packages.sh.tmpl'
  assert_grep_absent \
    "$RF_DOTFILES_ROOT/run_onchange_after_install-pixel-art.sh" \
    '^mkdir -p "\$ART_DIR"$' \
    '^mkdir -p "$ART_DIR"$ en run_onchange_after_install-pixel-art.sh' \
    -E
  assert_grep_absent \
    "$REPO_ROOT/dotfiles/dot_local/bin/executable_clavis-screenshot-annotate.sh" \
    '^mkdir -p /zt$' \
    '^mkdir -p /zt$ en executable_clavis-screenshot-annotate.sh' \
    -E
  assert_grep_absent \
    "$RF_DOTFILES_ROOT/dot_local/bin/executable_rf-kaku-board-sync" \
    'git clone --quiet "$REPO_URL" "$CLONE_DIR"' \
    'git clone --quiet "$REPO_URL" "$CLONE_DIR" en executable_rf-kaku-board-sync'
  assert_grep_absent \
    "$RF_DOTFILES_ROOT/dot_local/bin/executable_rf-kaku-board-sync" \
    'mkdir -p "$(dirname "$CLONE_DIR")"' \
    'mkdir -p "$(dirname "$CLONE_DIR")" en executable_rf-kaku-board-sync'
fi

if [[ ! -d "$KAKU_BOARD_DATA_ROOT" ]]; then
  mal "falta árbol kaku-board-data en $KAKU_BOARD_DATA_ROOT"
else
  ok "árbol kaku-board-data en $KAKU_BOARD_DATA_ROOT"
  assert_grep_absent \
    "$KAKU_BOARD_DATA_ROOT/Makefile" \
    'mkdir -p "$$(dirname "$(STORE)")"' \
    'mkdir -p "$$(dirname "$(STORE)")" en Makefile'
fi

printf 'test-chezmoi-slice: %d fallas\n' "$fallas"
[[ "$fallas" -eq 0 ]]
