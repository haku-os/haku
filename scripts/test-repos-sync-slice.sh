#!/usr/bin/env bash
# ==============================================================================
# test-repos-sync-slice.sh — Pruebas de Slice 11 para rf-repos-sync en haku.
# ==============================================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$REPO_ROOT/dotfiles"
CONF="$SRC/dot_config/ravn-wt/sync.conf"
HOOK="$SRC/.chezmoiscripts/07-timers/run_onchange_after_46-install-repos-sync.sh.tmpl"

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); printf '  [PASS] %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  [FAIL] %s\n' "$1" >&2; }
check() { local d="$1"; shift; if "$@"; then pass "$d"; else fail "$d"; fi; }

for tool in chezmoi git; do
  command -v "$tool" >/dev/null || { echo "falta $tool" >&2; exit 1; }
done

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# 1. Config declarativa y sin rutas /home/<user>
check "sync.conf declarativo y sin /home/<user>" bash -c "
  [[ -f '$CONF' ]] &&
  grep -Eq '^JOBS=[1-9][0-9]*$' '$CONF' &&
  grep -Eq '^COOLDOWN_MINUTES=[0-9]+$' '$CONF' &&
  grep -Eq '^FULL_SWEEP_DAYS=[0-9]+$' '$CONF' &&
  grep -Eq '^SYSTEMD_UNIT=rf-repos-sync$' '$CONF' &&
  ! grep -Fq '/home/' '$CONF' '$HOOK'
"

# 2. Render para usuario normal vs guest/sandbox
chezmoi execute-template --source="$SRC" \
  --override-data '{"chezmoi":{"username":"niri","homeDir":"/tmp/fake-niri"}}' \
  < "$HOOK" > "$WORK/hook-niri.sh"
check "hook renderizado para niri pasa bash -n" bash -n "$WORK/hook-niri.sh"

for u in guest sandbox; do
  chezmoi execute-template --source="$SRC" \
    --override-data "{\"chezmoi\":{\"username\":\"$u\",\"homeDir\":\"/tmp/fake-$u\"}}" \
    < "$HOOK" > "$WORK/hook-$u.sh"
  check "hook para $u hace exit 0 temprano" grep -qx 'exit 0' "$WORK/hook-$u.sh"
done

# 3. Modo headless: instala unidades, symlink y retira wrapper heredado
SB_HOME="$WORK/sb-home"
mkdir -p "$SB_HOME/.local/bin" "$WORK/fakebin"
printf '#!/usr/bin/env bash\n' > "$SB_HOME/.local/bin/rf-repos-sync"

RF_REPOS_SYNC_HOME="$SB_HOME" \
RF_REPOS_SYNC_SYSTEMCTL="/nonexistent/systemctl" \
  bash "$WORK/hook-niri.sh" >/dev/null

check "headless retira wrapper heredado" [ ! -e "$SB_HOME/.local/bin/rf-repos-sync" ]
check "headless crea rf-repos-sync.service" grep -q 'ExecStart=/usr/bin/ravn-wt sync --github --from-systemd' "$SB_HOME/.config/systemd/user/rf-repos-sync.service"
check "headless crea rf-repos-sync.timer" grep -q '^OnStartupSec=30s$' "$SB_HOME/.config/systemd/user/rf-repos-sync.timer"
check "headless habilita symlink timers.target.wants" [ -L "$SB_HOME/.config/systemd/user/timers.target.wants/rf-repos-sync.timer" ]

# 4. Bus activo con stub systemctl
cat > "$WORK/fakebin/systemctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${FAKE_SYSTEMCTL_LOG:?}"
exit 0
EOF
chmod +x "$WORK/fakebin/systemctl"
: > "$WORK/systemctl.log"
FAKE_SYSTEMCTL_LOG="$WORK/systemctl.log" \
RF_REPOS_SYNC_HOME="$SB_HOME" \
RF_REPOS_SYNC_SYSTEMCTL="$WORK/fakebin/systemctl" \
RF_REPOS_SYNC_NO_START=1 \
  bash "$WORK/hook-niri.sh" >/dev/null
check "bus activo ejecuta daemon-reload" grep -q -- '--user daemon-reload' "$WORK/systemctl.log"

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
