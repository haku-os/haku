#!/usr/bin/env bash
# Prueba aislada en sandbox para el instalador de pixel-art en haku.
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$REPO_ROOT/dotfiles/.chezmoiscripts/02-wallpapers/run_after_23-install-pixel-art.sh.tmpl"
PIXFETCH="$REPO_ROOT/dotfiles/dot_local/bin/executable_pixfetch"
KITTY_GRID="$REPO_ROOT/dotfiles/dot_local/bin/executable_kitty-grid"
ALEXSH_CONFIG="$REPO_ROOT/dotfiles/dot_config/fastfetch/alexsh.jsonc"
PIXFETCH_ENV="$REPO_ROOT/dotfiles/dot_config/environment.d/10-pixfetch.conf"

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

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/zips"
CALLS_LOG="$tmp/calls.log"
: >"$CALLS_LOG"

# Crear zips locales de prueba sin depender de `zip`
python3 - "$tmp/zips/nested.zip" "$tmp/zips/flat.zip" <<'PY'
import sys, zipfile
nested_path, flat_path = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(nested_path, "w") as zf:
    zf.writestr("pixel-art/a.png", b"\x89PNG\r\n\x1a\nfake-a")
with zipfile.ZipFile(flat_path, "w") as zf:
    zf.writestr("b.gif", b"GIF89a-fake-b")
PY

# Doble de prueba para curl
cat >"$tmp/bin/curl" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf 'curl %s\n' "$*" >>"$MOCK_CALLS_LOG"
if [[ -n "${MOCK_CURL_EXIT:-}" && "${MOCK_CURL_EXIT}" != "0" ]]; then
  exit "$MOCK_CURL_EXIT"
fi
out=""
while [[ $# -gt 0 ]]; do
  if [[ "$1" == "-o" ]]; then
    out="$2"
    shift 2
  else
    shift
  fi
done
cp "$MOCK_ZIP" "$out"
SH
chmod +x "$tmp/bin/curl"

# Directorios de PATH controlados para simular falta de curl y unzip
make_limited_bin() {
  local dest="$1" omit="$2"
  mkdir -p "$dest"
  local tool path
  for tool in bash find grep mktemp rm unzip curl cp chgrp chmod wc tr; do
    [[ "$tool" == "$omit" ]] && continue
    if path="$(command -v "$tool" 2>/dev/null)"; then
      ln -sf "$path" "$dest/$tool"
    fi
  done
}

make_limited_bin "$tmp/bin-no-curl" "curl"
make_limited_bin "$tmp/bin-no-unzip" "unzip"

run_installer() {
  local art_dir="$1" path_val="$2" zip_file="${3:-}" curl_exit="${4:-0}"
  env \
    PATH="$path_val" \
    PIXFETCH_DIR="$art_dir" \
    MOCK_CALLS_LOG="$CALLS_LOG" \
    MOCK_ZIP="$zip_file" \
    MOCK_CURL_EXIT="$curl_exit" \
    bash "$SCRIPT"
}

count_calls() {
  wc -l <"$CALLS_LOG" | tr -d ' '
}

# Caso 1: padre presente y $ART_DIR ausente
mkdir -p "$tmp/case1"
: >"$CALLS_LOG"
out="$(run_installer "$tmp/case1/pixel-art" "$tmp/bin:/usr/bin:/bin" "$tmp/zips/nested.zip")"
if [[ ! -e "$tmp/case1/pixel-art" && "$out" == *"no existe; se omite."* && "$(count_calls)" == "0" ]]; then
  pass "caso 1: padre presente y destino ausente omite sin crear ni invocar curl"
else
  fail "caso 1: inesperado (out='$out', calls=$(count_calls))"
fi

# Caso 2: padre inexistente
: >"$CALLS_LOG"
out="$(run_installer "$tmp/no-such-parent/pixel-art" "$tmp/bin:/usr/bin:/bin" "$tmp/zips/nested.zip")"
if [[ ! -e "$tmp/no-such-parent" && "$out" == *"no existe; se omite."* && "$(count_calls)" == "0" ]]; then
  pass "caso 2: padre inexistente omite sin crear ni invocar curl"
else
  fail "caso 2: inesperado (out='$out', calls=$(count_calls))"
fi

# Caso 3: falta curl
mkdir -p "$tmp/case3"
: >"$CALLS_LOG"
out="$(run_installer "$tmp/case3" "$tmp/bin-no-curl" "$tmp/zips/nested.zip")"
if [[ "$out" == *"falta curl; se omite."* && -z "$(ls -A "$tmp/case3")" ]]; then
  pass "caso 3: falta curl omite sin modificar destino"
else
  fail "caso 3: inesperado (out='$out')"
fi

# Caso 4: falta unzip
mkdir -p "$tmp/case4"
: >"$CALLS_LOG"
out="$(run_installer "$tmp/case4" "$tmp/bin-no-unzip" "$tmp/zips/nested.zip")"
if [[ "$out" == *"falta unzip; se omite."* && -z "$(ls -A "$tmp/case4")" ]]; then
  pass "caso 4: falta unzip omite sin modificar destino"
else
  fail "caso 4: inesperado (out='$out')"
fi

# Caso 5: zip con subcarpeta raíz pixel-art/a.png
mkdir -p "$tmp/case5"
: >"$CALLS_LOG"
run_installer "$tmp/case5" "$tmp/bin:/usr/bin:/bin" "$tmp/zips/nested.zip" >/dev/null
if [[ -f "$tmp/case5/a.png" && ! -e "$tmp/case5/pixel-art" && "$(count_calls)" == "1" ]]; then
  pass "caso 5: zip con subcarpeta pixel-art/ instala a.png en la raíz de destino"
else
  fail "caso 5: inesperado (calls=$(count_calls))"
fi

# Caso 6: zip plano con b.gif en raíz
mkdir -p "$tmp/case6"
: >"$CALLS_LOG"
run_installer "$tmp/case6" "$tmp/bin:/usr/bin:/bin" "$tmp/zips/flat.zip" >/dev/null
if [[ -f "$tmp/case6/b.gif" && "$(count_calls)" == "1" ]]; then
  pass "caso 6: zip plano instala b.gif en la raíz de destino"
else
  fail "caso 6: inesperado (calls=$(count_calls))"
fi

# Caso 7: permisos compartidos y preservación de setgid
mkdir -p "$tmp/case7"
chmod 2750 "$tmp/case7"
: >"$CALLS_LOG"
run_installer "$tmp/case7" "$tmp/bin:/usr/bin:/bin" "$tmp/zips/nested.zip" >/dev/null
dir_perm="$(stat -c '%a' "$tmp/case7")"
file_perm="$(stat -c '%a' "$tmp/case7/a.png")"
dir_other="$(( 8#$dir_perm & 8#7 ))"
file_other="$(( 8#$file_perm & 8#7 ))"
dir_grp="$(( (8#$dir_perm >> 3) & 8#7 ))"
file_grp="$(( (8#$file_perm >> 3) & 8#7 ))"
dir_sgid="$(( 8#$dir_perm & 8#2000 ))"
if [[ "$dir_other" -eq 0 && "$file_other" -eq 0 && "$((dir_grp & 5))" -eq 5 && "$((file_grp & 4))" -eq 4 && "$dir_sgid" -ne 0 ]]; then
  pass "caso 7: permisos g+rX,o-rwx y bit setgid preservado"
else
  fail "caso 7: permisos inesperados (dir=$dir_perm, file=$file_perm)"
fi
if chgrp wheel "$tmp/case7" 2>/dev/null; then
  assert_eq "caso 7: grupo wheel aplicado" "wheel" "$(stat -c '%G' "$tmp/case7/a.png")"
else
  pass "caso 7: entorno no permite chgrp wheel (validación tolerante)"
fi

# Caso 8: idempotencia
before_hash="$(sha256sum "$tmp/case5/a.png" | awk '{print $1}')"
: >"$CALLS_LOG"
out="$(run_installer "$tmp/case5" "$tmp/bin:/usr/bin:/bin" "$tmp/zips/nested.zip")"
after_hash="$(sha256sum "$tmp/case5/a.png" | awk '{print $1}')"
if [[ -z "$out" && "$(count_calls)" == "0" && "$before_hash" == "$after_hash" ]]; then
  pass "caso 8: segunda corrida es idempotente y silenciosa"
else
  fail "caso 8: inesperado (out='$out', calls=$(count_calls))"
fi

# Caso 9: fallo de red (curl sale con 22)
mkdir -p "$tmp/case9"
: >"$CALLS_LOG"
set +e
run_installer "$tmp/case9" "$tmp/bin:/usr/bin:/bin" "$tmp/zips/nested.zip" 22 >/dev/null 2>&1
rc=$?
set -e
if [[ "$rc" -ne 0 ]]; then
  pass "caso 9: fallo de red propaga salida distinta de 0 (rc=$rc)"
else
  fail "caso 9: curl falló con 22 pero el instalador salió 0"
fi

# Caso 10: higiene del script
hygiene_ok=1
if ! bash -n "$SCRIPT"; then
  fail "caso 10: bash -n falló"
  hygiene_ok=0
fi
if grep -Fq 'mkdir -p "$ART_DIR"' "$SCRIPT"; then
  fail "caso 10: contiene mkdir -p \"\$ART_DIR\""
  hygiene_ok=0
fi
if grep -Eq '/home/|/Users/' "$SCRIPT"; then
  fail "caso 10: contiene ruta personal hardcodeada"
  hygiene_ok=0
fi
if grep -Fq 'run_onchange_' "$SCRIPT"; then
  fail "caso 10: contiene run_onchange_"
  hygiene_ok=0
fi
if [[ "$hygiene_ok" -eq 1 ]]; then
  pass "caso 10: higiene estática correcta"
fi

# Caso 11: executable_pixfetch ejecutable y sintaxis Python válida
if [[ -x "$PIXFETCH" ]] && python3 -c 'import py_compile, sys; py_compile.compile(sys.argv[1], cfile=sys.argv[2], doraise=True)' "$PIXFETCH" "$tmp/pixfetch.pyc"; then
  pass "caso 11: executable_pixfetch es ejecutable y py_compile pasa"
else
  fail "caso 11: executable_pixfetch no es ejecutable o falla py_compile"
fi

# Caso 12: executable_pixfetch --pick en sandbox devuelve ruta válida de imagen
mkdir -p "$tmp/art-pick" "$tmp/cache"
printf '\x89PNG\r\n\x1a\nfake' >"$tmp/art-pick/sample.png"
picked="$(PIXFETCH_DIR="$tmp/art-pick" XDG_CACHE_HOME="$tmp/cache" "$PIXFETCH" --pick)"
if [[ "$picked" == "$tmp/art-pick/sample.png" && -f "$picked" ]]; then
  pass "caso 12: executable_pixfetch --pick devuelve ruta válida en sandbox"
else
  fail "caso 12: executable_pixfetch --pick inesperado (picked='$picked')"
fi

# Caso 13: executable_kitty-grid ejecutable, bash -n y dry-run
grid_out=""
if [[ -x "$KITTY_GRID" ]] && bash -n "$KITTY_GRID" && grid_out="$(GRID_DRY_RUN=1 GRID_COLS=2 GRID_ROWS=1 "$KITTY_GRID")" && [[ "$grid_out" == *"[dry-run] kitty"* ]]; then
  pass "caso 13: executable_kitty-grid es ejecutable, bash -n pasa y dry-run imprime [dry-run] kitty"
else
  fail "caso 13: executable_kitty-grid falló validación (out='$grid_out')"
fi

# Caso 14: alexsh.jsonc es JSON válido
if [[ -f "$ALEXSH_CONFIG" ]] && python3 -m json.tool "$ALEXSH_CONFIG" >/dev/null; then
  pass "caso 14: alexsh.jsonc es JSON válido"
else
  fail "caso 14: alexsh.jsonc ausente o JSON inválido"
fi

# Caso 15: 10-pixfetch.conf declara PIXFETCH_DIR=/z/pixel-art
if [[ -f "$PIXFETCH_ENV" ]] && grep -Fxq 'PIXFETCH_DIR=/z/pixel-art' "$PIXFETCH_ENV"; then
  pass "caso 15: 10-pixfetch.conf declara PIXFETCH_DIR=/z/pixel-art"
else
  fail "caso 15: 10-pixfetch.conf ausente o no declara PIXFETCH_DIR=/z/pixel-art"
fi

printf 'test-pixel-art-slice: %d ok, %d fallas\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
