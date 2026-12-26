#!/usr/bin/env bash
# Prueba aislada en sandbox para la integración del dúo google-dev en haku.
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOTFILES_DIR="$REPO_ROOT/dotfiles"
DUOS_YAML="$DOTFILES_DIR/.chezmoidata/duos.yaml"
GD_YAML="$DOTFILES_DIR/.chezmoidata/google-dev.yaml"
SETUP_TMPL="$DOTFILES_DIR/.chezmoiscripts/20-google-dev/run_onchange_after_40-setup-google-dev.sh.tmpl"

PASS=0
FAIL=0

pass() { printf 'ok   %s\n' "$1"; PASS=$((PASS + 1)); }
fail() { printf 'FAIL %s\n' "$1" >&2; FAIL=$((FAIL + 1)); }

assert_eq() {
  local label="$1" expected="$2" actual="$3"
  if [[ "$expected" == "$actual" ]]; then
    pass "$label"
  else
    fail "$label (esperado='$expected', actual='$actual')"
  fi
}

# 1. Declaraciones en datos
grep -Fq 'name: google-dev' "$DUOS_YAML" && pass "duos.yaml declara google-dev" || fail "duos.yaml no declara google-dev"
grep -Fq 'min_version: "0.1.1-1"' "$DUOS_YAML" && pass "duos.yaml fija min_version 0.1.1-1" || fail "duos.yaml sin min_version 0.1.1-1"
[[ -f "$GD_YAML" ]] && pass "existe google-dev.yaml" || fail "falta google-dev.yaml"

# 2. Higiene: no pisa storage.yaml ni synchub.yaml, sin chmod -R g+rwX
if grep -Eq 'chmod -R g\+rwX|archlinux-java|sdkmanager' "$SETUP_TMPL"; then
  fail "after_40 no debe reimplementar lógica del dúo"
else
  pass "after_40 delega limpiamente en google-dev-setup"
fi

# 3. Sandbox con chezmoi y google-dev-setup simulado
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/home/.config/chezmoi" "$tmp/src" "$tmp/root"
cp -a "$DOTFILES_DIR/." "$tmp/src/"
rm -rf "$tmp/src/.chezmoiscripts/00-base" "$tmp/src/.chezmoiscripts/00-duos" "$tmp/src/.chezmoiscripts/10-storage"

log="$tmp/calls.log"
: >"$log"
cat >"$tmp/bin/google-dev-setup" <<SH
#!/usr/bin/env bash
printf 'google-dev-setup %s\n' "\$*" >>"$log"
SH
chmod +x "$tmp/bin/google-dev-setup"

run_sb() {
  env \
    HOME="$tmp/home" \
    XDG_CONFIG_HOME="$tmp/home/.config" \
    XDG_DATA_HOME="$tmp/home/.local/share" \
    XDG_CACHE_HOME="$tmp/home/.cache" \
    PATH="$tmp/bin:/usr/bin:/bin" \
    HAKU_SYSTEM_ROOT="$tmp/root" \
    NO_COLOR=1 \
    chezmoi apply --source "$tmp/src" --destination "$tmp/home" --no-tty --force >/dev/null
}

run_sb
expected_args="google-dev-setup --java java-21-openjdk --sdk-root /opt/android-sdk --components platform-tools,platforms;android-35,build-tools;35.0.0 --chrome-link /usr/local/bin/google-chrome --root $tmp/root"
assert_eq "invoca google-dev-setup con flags de google-dev.yaml y --root" "$expected_args" "$(cat "$log")"

: >"$log"
run_sb
assert_eq "segunda corrida sin cambios es no-op (run_onchange_)" "" "$(cat "$log")"

# Cambiar google-dev.yaml dispara re-ejecución
printf '\n# trigger\n' >>"$tmp/src/.chezmoidata/google-dev.yaml"
run_sb
assert_eq "re-ejecuta al cambiar google-dev.yaml" "$expected_args" "$(cat "$log")"

# 4. Comprobación opcional de retiro en orígenes
if [[ -n "${RF_DOTFILES_ROOT:-}" && -d "$RF_DOTFILES_ROOT" ]]; then
  if [[ -e "$RF_DOTFILES_ROOT/dot_local/bin/executable_rf-android-backup" ]]; then
    fail "rf-android-backup sigue en rf-dotfiles"
  else
    pass "rf-android-backup retirado de rf-dotfiles"
  fi
fi

if [[ -n "${WORKSTATION_ROOT:-}" && -d "$WORKSTATION_ROOT" ]]; then
  if [[ -e "$WORKSTATION_ROOT/scripts/android-stack" ]]; then
    fail "scripts/android-stack sigue en workstation"
  else
    pass "scripts/android-stack retirado de workstation"
  fi
fi

printf 'test-google-dev-slice: %d ok, %d fallas\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
