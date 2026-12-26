#!/usr/bin/env bash
# ==============================================================================
# test-seed-vscode-config-slice.sh — Pruebas de Slice 11 para el hook
# run_after_seed-vscode-config.sh.tmpl consumiendo el dúo vscode-config.
# ==============================================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$REPO_ROOT/dotfiles"
DUOS="$SRC/.chezmoidata/duos.yaml"
MANIFEST="$SRC/.chezmoidata/mcp-servers.json"
HOOK="$SRC/.chezmoiscripts/30-editors/run_after_seed-vscode-config.sh.tmpl"

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); printf '  [PASS] %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  [FAIL] %s\n' "$1" >&2; }
check() { local d="$1"; shift; if "$@"; then pass "$d"; else fail "$d"; fi; }

for tool in chezmoi jq; do
  command -v "$tool" >/dev/null || { echo "falta $tool" >&2; exit 1; }
done

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# 1. duos.yaml y mcp-servers.json válidos
check "duos.yaml declara vscode-config" grep -q 'name: vscode-config' "$DUOS"
check "duos.yaml apunta a aur-vscode-config-arch" grep -q 'haku-os/aur-vscode-config-arch.git' "$DUOS"
check "mcp-servers.json define personal-agents" jq -e '.groups["personal-agents"] | length >= 1' "$MANIFEST" >/dev/null

# 2. Render y bash -n
chezmoi execute-template --source="$SRC" < "$HOOK" > "$WORK/seed-hook.sh"
check "hook renderizado pasa bash -n" bash -n "$WORK/seed-hook.sh"
check "hook no usa /tmp/extension_install_err.log" bash -c "! grep -Fq '/tmp/extension_install_err.log' '$WORK/seed-hook.sh'"

# 3. Stubs para probar ejecución como guest (skip) y como niri (invoca dúo)
mkdir -p "$WORK/bin" "$WORK/home-niri" "$WORK/home-classic"
CALL_LOG="$WORK/calls.log"
: > "$CALL_LOG"

cat > "$WORK/bin/id" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == "-un" ]]; then
  echo "${FAKE_ID_USER:-niri}"
  exit 0
fi
exec /usr/bin/id "$@"
EOF

cat > "$WORK/bin/getent" <<EOF
#!/usr/bin/env bash
if [[ "\${1:-}" == "passwd" ]]; then
  case "\${2:-}" in
    niri) echo "niri:x:1000:1000::${WORK}/home-niri:/bin/bash"; exit 0 ;;
    niri-classic) echo "niri-classic:x:1001:1001::${WORK}/home-classic:/bin/bash"; exit 0 ;;
  esac
  exit 2
fi
exec /usr/bin/getent "\$@"
EOF

cat > "$WORK/bin/sudo" <<EOF
#!/usr/bin/env bash
printf 'sudo %s\n' "\$*" >> "$CALL_LOG"
exit 0
EOF

cat > "$WORK/bin/seed-vscode-config" <<EOF
#!/usr/bin/env bash
printf 'seed HOME=%s args=%s\n' "\$HOME" "\$*" >> "$CALL_LOG"
exit 0
EOF

chmod +x "$WORK/bin/"*

# guest sale con 0 sin invocar nada
PATH="$WORK/bin:$PATH" FAKE_ID_USER=guest \
  VSCODE_SEED_BIN="$WORK/bin/seed-vscode-config" \
  VSCODE_SEED_MANIFEST="$MANIFEST" \
  bash "$WORK/seed-hook.sh" >/dev/null
check "guest sale con 0 sin invocar stubs" [ ! -s "$CALL_LOG" ]

# niri siembra niri directo y niri-classic vía sudo
PATH="$WORK/bin:$PATH" FAKE_ID_USER=niri \
  VSCODE_SEED_BIN="$WORK/bin/seed-vscode-config" \
  VSCODE_SEED_MANIFEST="$MANIFEST" \
  bash "$WORK/seed-hook.sh" >/dev/null
check "niri invoca seed-vscode-config directo" grep -Fq "seed HOME=$WORK/home-niri" "$CALL_LOG"
check "niri-classic se invoca vía sudo -u" grep -Fq "sudo -u niri-classic -H $WORK/bin/seed-vscode-config" "$CALL_LOG"

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
