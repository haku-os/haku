#!/usr/bin/env bash
# ==============================================================================
# test-screenshots-slice.sh — Pruebas de Slice 12 (capturas en /zt) en haku.
# Asume que el usuario `niri` existe en el entorno objetivo.
# ==============================================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$REPO_ROOT/dotfiles"
SATTY_CONF="$SRC/dot_config/satty/config.toml"
SCRIPT="$SRC/dot_local/bin/executable_clavis-screenshot-annotate.sh"

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); printf '  [PASS] %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  [FAIL] %s\n' "$1" >&2; }
check() { local d="$1"; shift; if "$@"; then pass "$d"; else fail "$d"; fi; }

for tool in chezmoi python3 bash; do
  command -v "$tool" >/dev/null || { echo "falta $tool" >&2; exit 1; }
done

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
: > "$WORK/chezmoi.toml"

# 1. satty config.toml válido y apuntando a /zt sin subcarpeta
check "satty config.toml existe y es TOML válido" python3 -c "
import tomllib
with open('$SATTY_CONF', 'rb') as f:
    cfg = tomllib.load(f)
g = cfg['general']
assert g['output-filename'] == '/zt/Screenshot from %Y-%m-%d %H-%M-%S.png', g
assert g['save-after-copy'] is True
assert 'save-to-file' in g['actions-on-enter']
assert 'save-to-clipboard' in g['actions-on-enter']
"

# 2. Script ejecutable, sintaxis limpia y sin mkdir -p /zt
check "clavis-screenshot-annotate.sh es ejecutable" [ -x "$SCRIPT" ]
check "clavis-screenshot-annotate.sh pasa bash -n" bash -n "$SCRIPT"
check "clavis-screenshot-annotate.sh no hace mkdir -p /zt" bash -c "! grep -Eq '^mkdir -p /zt$' '$SCRIPT'"

# 3. chezmoi managed para usuario `niri` incluye ambos archivos
managed="$(chezmoi managed \
  --source="$SRC" \
  --config="$WORK/chezmoi.toml" \
  --persistent-state="$WORK/state.boltdb" \
  --override-data '{"chezmoi":{"username":"niri","homeDir":"/tmp/fake-niri"}}' \
  --include=files -p relative)"
check "chezmoi managed (niri) incluye .config/satty/config.toml" grep -Fxq '.config/satty/config.toml' <<<"$managed"
check "chezmoi managed (niri) incluye .local/bin/clavis-screenshot-annotate.sh" grep -Fxq '.local/bin/clavis-screenshot-annotate.sh' <<<"$managed"

# 4. Pruebas funcionales con stubs (cancelación y captura válida)
mkdir -p "$WORK/bin"
CALL_LOG="$WORK/calls.log"
: > "$CALL_LOG"

cat > "$WORK/bin/slurp" <<'EOF'
#!/usr/bin/env bash
printf 'slurp %s\n' "$*" >> "${CALL_LOG:?}"
if [[ "${FAKE_SLURP_CANCEL:-0}" == "1" ]]; then
  exit 1
fi
printf '%s\n' "${FAKE_SLURP_GEOM:-}"
EOF

cat > "$WORK/bin/grim" <<'EOF'
#!/usr/bin/env bash
printf 'grim %s\n' "$*" >> "${CALL_LOG:?}"
printf 'FAKE_PNG_DATA'
EOF

cat > "$WORK/bin/satty" <<'EOF'
#!/usr/bin/env bash
data="$(cat)"
printf 'satty %s len=%d\n' "$*" "${#data}" >> "${CALL_LOG:?}"
EOF

chmod +x "$WORK/bin/"*

# Caso A: usuario cancela slurp -> sale 0 sin llamar grim ni satty
: > "$CALL_LOG"
PATH="$WORK/bin:$PATH" CALL_LOG="$CALL_LOG" FAKE_SLURP_CANCEL=1 bash "$SCRIPT"
check "cancelación de slurp no llama grim ni satty" bash -c "! grep -Eq '^(grim|satty) ' '$CALL_LOG'"

# Caso B: geometría vacía -> sale 0 sin llamar grim ni satty
: > "$CALL_LOG"
PATH="$WORK/bin:$PATH" CALL_LOG="$CALL_LOG" FAKE_SLURP_GEOM="" bash "$SCRIPT"
check "geometría vacía no llama grim ni satty" bash -c "! grep -Eq '^(grim|satty) ' '$CALL_LOG'"

# Caso C: captura válida -> encadena grim -g <geom> - hacia satty --filename -
: > "$CALL_LOG"
PATH="$WORK/bin:$PATH" CALL_LOG="$CALL_LOG" FAKE_SLURP_GEOM="10,20 300x200" bash "$SCRIPT"
check "captura válida invoca grim -g 10,20 300x200 -" grep -Fq 'grim -g 10,20 300x200 -' "$CALL_LOG"
check "captura válida invoca satty --filename - con datos" grep -Fq 'satty --filename - len=13' "$CALL_LOG"

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
