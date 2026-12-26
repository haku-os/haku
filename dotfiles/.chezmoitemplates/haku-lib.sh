# Librería compartida para scripts orquestados por chezmoi en haku.
set -Eeuo pipefail

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  _HAKU_RESET=$'\033[0m'
  _HAKU_DIM=$'\033[2m'
  _HAKU_GREEN=$'\033[32m'
  _HAKU_YELLOW=$'\033[33m'
  _HAKU_RED=$'\033[31m'
  _HAKU_CYAN=$'\033[36m'
else
  _HAKU_RESET=""
  _HAKU_DIM=""
  _HAKU_GREEN=""
  _HAKU_YELLOW=""
  _HAKU_RED=""
  _HAKU_CYAN=""
fi

haku_ok() {
  printf '%s▸ [%-8s]%s %s✓%s %s\n' "$_HAKU_CYAN" "$1" "$_HAKU_RESET" "$_HAKU_GREEN" "$_HAKU_RESET" "$2"
}

haku_skip() {
  printf '%s▸ [%-8s]%s %s• %s%s\n' "$_HAKU_CYAN" "$1" "$_HAKU_RESET" "$_HAKU_DIM" "$2" "$_HAKU_RESET"
}

haku_warn() {
  printf '%s▸ [%-8s]%s %s!%s %s\n' "$_HAKU_CYAN" "$1" "$_HAKU_RESET" "$_HAKU_YELLOW" "$_HAKU_RESET" "$2"
}

haku_die() {
  printf '%s▸ [%-8s]%s %s✗%s %s\n' "$_HAKU_CYAN" "$1" "$_HAKU_RESET" "$_HAKU_RED" "$_HAKU_RESET" "$2" >&2
  exit 1
}

# Ejecuta un comando manteniendo salida limpia; en caso de error vuelca el log completo.
haku_run() {
  local scope="$1"
  local label="$2"
  shift 2

  if [[ "${HAKU_VERBOSE:-0}" == "1" ]]; then
    "$@"
    haku_ok "$scope" "$label"
    return 0
  fi

  local log_file status
  log_file="$(mktemp)"
  if "$@" >"$log_file" 2>&1; then
    rm -f "$log_file"
    haku_ok "$scope" "$label"
    return 0
  else
    status=$?
    printf '%s▸ [%-8s]%s %s✗%s %s (exit %d)\n' \
      "$_HAKU_CYAN" "$scope" "$_HAKU_RESET" "$_HAKU_RED" "$_HAKU_RESET" "$label" "$status" >&2
    cat "$log_file" >&2
    rm -f "$log_file"
    return "$status"
  fi
}

haku_system_root() {
  local root="${HAKU_SYSTEM_ROOT:-/}"
  if [[ "$root" != / ]]; then
    root="${root%/}"
  fi
  printf '%s\n' "$root"
}

haku_path_prefix() {
  local root
  root="$(haku_system_root)"
  if [[ "$root" == / ]]; then
    printf ''
  else
    printf '%s' "$root"
  fi
}

haku_sudo_prime() {
  if [[ -t 0 ]] && ! sudo -n true 2>/dev/null; then
    sudo -v
  fi
}
