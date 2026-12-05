#!/usr/bin/env bash
# Prueba de scripts/fix-shared-acl.sh: grupo, mask, default ACL e idempotencia.
set -Eeuo pipefail

T="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$T/scripts/fix-shared-acl.sh"
GROUP="$(id -gn)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

fallas=0
ok(){ printf 'ok   %s\n' "$*"; }
mal(){ printf 'FALLA %s\n' "$*"; fallas=$((fallas + 1)); }

root="$tmp/shared"
mkdir -p "$root/sub"
printf 'texto\n' > "$root/plain.txt"
printf '#!/bin/sh\n' > "$root/run.sh"
chmod 640 "$root/plain.txt"
chmod 750 "$root/run.sh"
chmod 750 "$root/sub"
# Simula el problema real: entrada de grupo rwx pero mask recortada a r-x.
setfacl -m g:"$GROUP":rwx -m m::r-x "$root/plain.txt" "$root/sub"

SHARED_ACL_GROUP="$GROUP" "$SCRIPT" "$root"

# Archivo: grupo rw, sin execute agregado, mask completa.
[[ "$(stat -c %A "$root/plain.txt")" == *"rw-"* ]] && ok 'archivo con grupo rw' || mal 'archivo sin grupo rw'
[[ ! -x "$root/plain.txt" ]] && ok 'archivo no ejecutable no ganó execute' || mal 'archivo ganó execute'
getfacl -p "$root/plain.txt" | grep -qx 'mask::rwx' && ok 'mask de archivo en rwx' || mal 'mask de archivo recortada'

# Script: conserva execute de grupo.
[[ -x "$root/run.sh" ]] && ok 'script sigue ejecutable' || mal 'script perdió execute'

# Directorio: setgid + mask + default mask.
[[ "$(stat -c %a "$root/sub")" == 2* ]] && ok 'directorio con setgid' || mal 'directorio sin setgid'
getfacl -p "$root/sub" | grep -qx 'mask::rwx' && ok 'mask de directorio en rwx' || mal 'mask de directorio recortada'
getfacl -p "$root/sub" | grep -qx 'default:mask::rwx' && ok 'default mask en rwx' || mal 'default mask recortada'
getfacl -p "$root/sub" | grep -q "^default:group:$GROUP:rwx" && ok 'default group en rwx' || mal 'default group incompleto'

# Idempotencia: la segunda corrida no cambia nada.
antes="$(getfacl -R -p "$root" 2>/dev/null)"
SHARED_ACL_GROUP="$GROUP" "$SCRIPT" "$root"
despues="$(getfacl -R -p "$root" 2>/dev/null)"
[[ "$antes" == "$despues" ]] && ok 'idempotente' || mal 'la segunda corrida cambió ACLs'

printf 'test-shared-acl: %d fallas\n' "$fallas"
[[ "$fallas" -eq 0 ]]
