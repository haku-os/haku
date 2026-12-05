#!/usr/bin/env bash
# Repara permisos y ACLs de los directorios compartidos (/z*) para que
# cualquier miembro del grupo compartido pueda crear, modificar y borrar.
# Idempotente: correrlo dos veces deja el mismo estado.
#
# Uso:
#   sudo scripts/fix-shared-acl.sh              # todos los /z*
#   sudo scripts/fix-shared-acl.sh /z /zt       # solo esos
#   scripts/fix-shared-acl.sh public            # un directorio propio (sin sudo)
#
# Variables: SHARED_ACL_GROUP (default: wheel)
set -Eeuo pipefail

GROUP="${SHARED_ACL_GROUP:-wheel}"

roots=("$@")
if [ ${#roots[@]} -eq 0 ]; then
  shopt -s nullglob
  roots=(/z*)
fi

for root in "${roots[@]}"; do
  [ -d "$root" ] || continue
  # Grupo compartido.
  find "$root" -xdev ! -group "$GROUP" -exec chgrp "$GROUP" {} + 2>/dev/null || true
  # Bits de grupo: rw para archivos, rwx + setgid para directorios.
  # X solo agrega execute a lo que ya es ejecutable o es directorio.
  find "$root" -xdev -type f -exec chmod g+rwX {} + 2>/dev/null || true
  find "$root" -xdev -type d -exec chmod g+rwxs {} + 2>/dev/null || true
  # ACL de acceso: entrada del grupo y mask sin recortar.
  find "$root" -xdev -exec setfacl -m g:"$GROUP":rwx -m m::rwx {} + 2>/dev/null || true
  # ACL default: lo que nazca adentro hereda grupo y mask completos.
  find "$root" -xdev -type d -exec setfacl -d -m g:"$GROUP":rwx -m m::rwx {} + 2>/dev/null || true
done
