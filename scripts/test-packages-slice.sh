#!/usr/bin/env bash
# Prueba aislada en sandbox para el catálogo packages.json y su instalador declarativo.
# No modifica el sistema ni requiere privilegios root.
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOTFILES_DIR="$REPO_ROOT/dotfiles"
PACKAGES_JSON="$DOTFILES_DIR/.chezmoidata/packages.json"
INSTALLER_TMPL="$DOTFILES_DIR/.chezmoiscripts/00-base/run_onchange_before_05-install-packages.sh.tmpl"

PASS=0
FAIL=0

pass() {
  printf 'ok   %s\n' "$1"
  PASS=$((PASS + 1))
}

fail() {
  printf 'FAIL %s\n' "$1" >&2
  FAIL=$((FAIL + 1))
}

assert_eq() {
  local label="$1" expected="$2" actual="$3"
  if [[ "$expected" == "$actual" ]]; then
    pass "$label"
  else
    fail "$label (esperado='$expected', actual='$actual')"
  fi
}

assert_contains() {
  local label="$1" file="$2" pattern="$3"
  if grep -Eq "$pattern" "$file"; then
    pass "$label"
  else
    fail "$label (no se encontró /$pattern/ en $file)"
  fi
}

assert_not_contains() {
  local label="$1" file="$2" pattern="$3"
  if grep -Eq "$pattern" "$file"; then
    fail "$label (encontrado patrón prohibido /$pattern/ en $file)"
  else
    pass "$label"
  fi
}

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

# 1. Integridad y paridad del catálogo
jq -e '.packages.official and .packages.personal and .packages.aur' "$PACKAGES_JSON" >/dev/null \
  && pass "packages.json es JSON válido con claves official, personal y aur" \
  || fail "packages.json inválido o faltan claves"

dups="$(jq -r '.packages | to_entries[] | .value[]' "$PACKAGES_JSON" | sort | uniq -d)"
assert_eq "packages.json sin paquetes duplicados" "" "$dups"

for chrome in google-chrome google-chrome-beta google-chrome-canary google-chrome-dev; do
  jq -e --arg p "$chrome" '.packages.aur | index($p) != null' "$PACKAGES_JSON" >/dev/null \
    && pass "packages.json conserva $chrome" \
    || fail "packages.json perdió $chrome"
done

# 2. Higiene del instalador (sin lógica de otros slices)
for forbidden in 'archlinux-java' 'sdkmanager' 'chmod -R g\+rwX' 'wallpaper-collection'; do
  assert_not_contains "instalador sin $forbidden" "$INSTALLER_TMPL" "$forbidden"
done

# 3. Orden lexicográfico en chezmoi: 00-base/before_05 < 00-duos/before_10
test_phase_order() {
  local s1="00-base/run_onchange_before_05-install-packages.sh.tmpl"
  local s2="00-duos/run_onchange_before_10-install-duos.sh.tmpl"
  local first
  first="$(printf '%s\n%s\n' "$s2" "$s1" | LC_ALL=C sort | head -n1)"
  assert_eq "00-base/before_05 corre antes que 00-duos/before_10" "$s1" "$first"
}
test_phase_order

# 4. Helpers para sandbox con chezmoi + pacman/yay/sudo simulados
setup_sandbox() {
  local name="$1"
  local sb="$tmp_dir/$name"
  mkdir -p "$sb/bin" "$sb/home/.config/chezmoi" "$sb/src" "$sb/state"
  cp -a "$DOTFILES_DIR/." "$sb/src/"

  # Catálogo pequeño para probar todos los casos de borde con rapidez
  cat >"$sb/src/.chezmoidata/packages.json" <<'JSON'
{
  "packages": {
    "official": [
      "git",
      "ripgrep",
      "omarchy/hermes-desktop"
    ],
    "personal": [
      "herdr",
      "openboard"
    ],
    "aur": [
      "google-chrome",
      "yay-already-installed"
    ]
  }
}
JSON

  # Simular únicamente el script de paquetes (sin tocar 00-duos, 10-storage ni 20-google-dev)
  rm -rf "$sb/src/.chezmoiscripts/00-duos" "$sb/src/.chezmoiscripts/10-storage" "$sb/src/.chezmoiscripts/20-google-dev"

  cat >"$sb/bin/sudo" <<'SH'
#!/usr/bin/env bash
if [[ "${MOCK_NO_SUDO:-0}" == "1" ]]; then
  exit 1
fi
if [[ "${1:-}" == "-n" && "${2:-}" == "true" ]]; then
  exit 0
fi
if [[ "${1:-}" == "-v" ]]; then
  exit 0
fi
exec "$@"
SH

  cat >"$sb/bin/pacman" <<'SH'
#!/usr/bin/env bash
STATE="${MOCK_STATE_DIR:?}"
LOG="${MOCK_LOG:?}"
cmd="${1:-}"
shift || true
case "$cmd" in
  -Qi)
    pkg="${1##*/}"
    grep -Fxq "$pkg" "$STATE/installed"
    ;;
  -Si)
    pkg="$1"
    grep -Fxq "$pkg" "$STATE/available"
    ;;
  -Qu)
    pkg="$1"
    [[ -f "$STATE/upgradable" ]] && grep -Fxq "$pkg" "$STATE/upgradable"
    ;;
  -S)
    printf 'pacman -S %s\n' "$*" >>"$LOG"
    for arg in "$@"; do
      [[ "$arg" == -* ]] && continue
      printf '%s\n' "${arg##*/}" >>"$STATE/installed"
    done
    ;;
  *)
    exit 0
    ;;
esac
SH

  cat >"$sb/bin/yay" <<'SH'
#!/usr/bin/env bash
STATE="${MOCK_STATE_DIR:?}"
LOG="${MOCK_LOG:?}"
if [[ "${1:-}" == "-S" ]]; then
  shift
  printf 'yay -S %s\n' "$*" >>"$LOG"
  for arg in "$@"; do
    [[ "$arg" == -* ]] && continue
    printf '%s\n' "${arg##*/}" >>"$STATE/installed"
  done
fi
SH

  chmod +x "$sb/bin/sudo" "$sb/bin/pacman" "$sb/bin/yay"
  printf '%s\n' "git" "yay-already-installed" >"$sb/state/installed"
  printf '%s\n' "git" "ripgrep" "omarchy/hermes-desktop" "herdr" "openboard" >"$sb/state/available"
  : >"$sb/state/calls.log"
  printf '%s\n' "$sb"
}

run_sb_chezmoi() {
  local sb="$1"
  shift
  env \
    HOME="$sb/home" \
    XDG_CONFIG_HOME="$sb/home/.config" \
    XDG_DATA_HOME="$sb/home/.local/share" \
    XDG_CACHE_HOME="$sb/home/.cache" \
    PATH="$sb/bin:/usr/bin:/bin" \
    MOCK_STATE_DIR="$sb/state" \
    MOCK_LOG="$sb/state/calls.log" \
    NO_COLOR=1 \
    "$@" \
    chezmoi apply --source "$sb/src" --destination "$sb/home" --no-tty --force
}

# 5. Caso A: instala faltantes (incl. repo/paquete), omite ya instalados y no re-ejecuta sin cambios
sb_a="$(setup_sandbox "case-a")"
run_sb_chezmoi "$sb_a" >/dev/null
assert_contains "instala ripgrep" "$sb_a/state/calls.log" 'pacman -S --needed --noconfirm.*ripgrep'
assert_contains "instala omarchy/hermes-desktop con prefijo" "$sb_a/state/calls.log" 'pacman -S --needed --noconfirm.*omarchy/hermes-desktop'
assert_contains "instala herdr y openboard" "$sb_a/state/calls.log" 'pacman -S --needed --noconfirm.*herdr openboard'
assert_not_contains "omite git ya instalado" "$sb_a/state/calls.log" 'pacman -S.*\bgit\b'
assert_contains "instala google-chrome vía yay" "$sb_a/state/calls.log" 'yay -S --needed --noconfirm google-chrome'
assert_not_contains "omite yay-already-installed" "$sb_a/state/calls.log" 'yay -S.*yay-already-installed'

: >"$sb_a/state/calls.log"
run_sb_chezmoi "$sb_a" >/dev/null
assert_eq "segunda corrida sin cambios es no-op (run_onchange_)" "" "$(cat "$sb_a/state/calls.log")"

# 6. Caso B: cambiar packages.json dispara nueva ejecución y detecta actualización de herdr
sed -i 's/"openboard"/"openboard",\n      "jq"/' "$sb_a/src/.chezmoidata/packages.json"
printf '%s\n' "jq" >>"$sb_a/state/available"
printf '%s\n' "herdr" >"$sb_a/state/upgradable"
run_sb_chezmoi "$sb_a" >/dev/null
assert_contains "re-ejecuta al cambiar packages.json e instala jq" "$sb_a/state/calls.log" 'pacman -S --needed --noconfirm.*jq'
assert_contains "incluye herdr si tiene actualización pendiente" "$sb_a/state/calls.log" 'pacman -S --needed --noconfirm.*herdr'

# 7. Caso C: sintaxis válida del script renderizado
rendered="$tmp_dir/rendered.sh"
chezmoi execute-template --source "$sb_a/src" <"$INSTALLER_TMPL" >"$rendered"
bash -n "$rendered" && pass "script renderizado pasa bash -n" || fail "script renderizado falló bash -n"

# 8. Caso D: manejo sin sudo (aviso limpio por defecto, fallo con HAKU_APPLY_FULL=1)
sb_b="$(setup_sandbox "case-b")"
if out="$(run_sb_chezmoi "$sb_b" MOCK_NO_SUDO=1 2>&1)"; then
  pass "sin sudo sale 0 con aviso limpio"
  [[ "$out" == *"sin privilegios sudo"* ]] && pass "muestra aviso claro sin sudo" || fail "faltó aviso claro sin sudo: $out"
else
  fail "sin sudo no debe fallar por defecto"
fi
assert_eq "sin sudo no llama pacman ni yay" "" "$(cat "$sb_b/state/calls.log")"

sb_c="$(setup_sandbox "case-c")"
if run_sb_chezmoi "$sb_c" MOCK_NO_SUDO=1 HAKU_APPLY_FULL=1 >/dev/null 2>&1; then
  fail "HAKU_APPLY_FULL=1 sin sudo debe fallar"
else
  pass "HAKU_APPLY_FULL=1 sin sudo falla con código distinto de 0"
fi

# 9. Comprobación opcional de retiro en rf-dotfiles (cuando se pasa RF_DOTFILES_ROOT)
if [[ -n "${RF_DOTFILES_ROOT:-}" && -d "$RF_DOTFILES_ROOT" ]]; then
  for legacy in ".chezmoidata/packages.json" "run_onchange_before_01-install-packages.sh.tmpl"; do
    if [[ -e "$RF_DOTFILES_ROOT/$legacy" ]]; then
      fail "sigue existiendo en rf-dotfiles: $legacy"
    else
      pass "retirado de rf-dotfiles: $legacy"
    fi
  done
fi

printf 'test-packages-slice: %d ok, %d fallas\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
