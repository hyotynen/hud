#!/usr/bin/env bash
set -euo pipefail

REPO="${HUD_REPO:-hyotynen/hud}"
API_BASE="${HUD_API_BASE:-https://api.github.com}"
ARCHIVE_BASE="${HUD_ARCHIVE_BASE:-https://github.com}"
FINLAND_URL="https://download.geofabrik.de/europe/finland-latest.osm.pbf"
DEFAULT_APP_REF="feature/navigation"
ASSUME_YES=0
DIR_FLAG=""
PORT_FLAG=""
BIND_FLAG=""

log() { printf '\n==> %s\n' "$*"; }
warn() { printf 'Warning: %s\n' "$*" >&2; }
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Install or update HUD with a self-hosted Valhalla routing server.

Usage:
  server/install.sh [options]

Options:
  -y, --yes        Accept all defaults (useful for updates and automation)
      --dir DIR    Install directory
      --port PORT  HTTP port exposed by the HUD container
      --bind IP    Host address to bind (0.0.0.0 or 127.0.0.1)
  -h, --help       Show this help

Environment overrides:
  HUD_VERSION, HUD_ROUTING, HUD_COUNTRY, VALHALLA_TILE_URLS,
  HUD_UPDATE_APP, HUD_UPDATE_IMAGES,
  VALHALLA_BUILD_ELEVATION, VALHALLA_BUILD_ADMINS,
  VALHALLA_BUILD_TIME_ZONES, VALHALLA_WAIT_SECONDS, HUD_ASSET_URL
EOF
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}

ask() {
  local out_var="$1" prompt_text="$2" default_value="$3" input=""
  if [ "$ASSUME_YES" = "1" ]; then
    printf -v "$out_var" '%s' "$default_value"
    return
  fi
  read -r -p "$prompt_text [$default_value]: " input || input=""
  input="${input:-$default_value}"
  printf -v "$out_var" '%s' "$input"
}

ask_yes_no() {
  local out_var="$1" prompt_text="$2" default_answer="$3" input="" hint="[y/N]"
  case "$default_answer" in y|Y) default_answer=y; hint="[Y/n]" ;; *) default_answer=n ;; esac
  if [ "$ASSUME_YES" = "1" ]; then
    printf -v "$out_var" '%s' "$default_answer"
    return
  fi
  read -r -p "$prompt_text $hint: " input || input=""
  input="${input:-$default_answer}"
  case "$input" in
    y|Y|yes|YES) printf -v "$out_var" '%s' y ;;
    n|N|no|NO) printf -v "$out_var" '%s' n ;;
    *) printf -v "$out_var" '%s' "$default_answer" ;;
  esac
}

normalize_bool() {
  case "${1,,}" in
    true|1|yes|y|force) printf 'True' ;;
    *) printf 'False' ;;
  esac
}

bool_to_yn() {
  if [ "$(normalize_bool "$1")" = "True" ]; then printf 'y'; else printf 'n'; fi
}

read_env_value() {
  local key="$1" file="$2" line value=""
  [ -f "$file" ] || { printf ''; return; }
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      "$key="*) value="${line#*=}" ;;
    esac
  done < "$file"
  value="${value%\"}"
  value="${value#\"}"
  value="${value%\'}"
  value="${value#\'}"
  printf '%s' "$value"
}

while [ $# -gt 0 ]; do
  case "$1" in
    -y|--yes) ASSUME_YES=1; shift ;;
    --dir)
      [ $# -ge 2 ] || die "--dir requires a directory"
      DIR_FLAG="$2"; shift 2 ;;
    --dir=*) DIR_FLAG="${1#*=}"; shift ;;
    --port)
      [ $# -ge 2 ] || die "--port requires a number"
      PORT_FLAG="$2"; shift 2 ;;
    --port=*) PORT_FLAG="${1#*=}"; shift ;;
    --bind)
      [ $# -ge 2 ] || die "--bind requires an address"
      BIND_FLAG="$2"; shift 2 ;;
    --bind=*) BIND_FLAG="${1#*=}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1 (use --help)" ;;
  esac
done

require_cmd docker
require_cmd curl
require_cmd tar

if docker compose version >/dev/null 2>&1; then
  COMPOSE=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  COMPOSE=(docker-compose)
else
  die "Docker Compose is required (docker compose or docker-compose)."
fi

if ! docker info >/dev/null 2>&1; then
  die "Cannot talk to the Docker daemon. Run as root or add this user to the docker group."
fi

SCRIPT_PATH="${BASH_SOURCE[0]:-}"
SCRIPT_DIR=""
if [ -f "$SCRIPT_PATH" ]; then
  SCRIPT_DIR="$(cd -- "$(dirname -- "$SCRIPT_PATH")" >/dev/null 2>&1 && pwd || true)"
fi

if [ -n "$DIR_FLAG" ]; then
  DEFAULT_DIR="$DIR_FLAG"
elif [ -n "${HUD_DIR:-}" ]; then
  DEFAULT_DIR="$HUD_DIR"
elif [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/.env" ]; then
  DEFAULT_DIR="$SCRIPT_DIR"
elif [ "$(id -u)" -eq 0 ]; then
  DEFAULT_DIR="/opt/hud"
else
  DEFAULT_DIR="$HOME/hud-server"
fi

DEFAULT_ROUTING_RAW="$(read_env_value HUD_ROUTING "$DEFAULT_DIR/.env")"
[ -n "$DEFAULT_ROUTING_RAW" ] || DEFAULT_ROUTING_RAW="True"
DEFAULT_ROUTING="$(normalize_bool "$DEFAULT_ROUTING_RAW")"
if [ -n "${HUD_ROUTING:-}" ]; then
  ROUTING_DEFAULT="$(normalize_bool "$HUD_ROUTING")"
else
  ROUTING_DEFAULT="$DEFAULT_ROUTING"
fi

log "HUD server installer"
ask_yes_no WITH_ROUTING "Install HUD with routing features (Valhalla)" "$(bool_to_yn "$ROUTING_DEFAULT")"
WITH_ROUTING="$(normalize_bool "$WITH_ROUTING")"
ask INSTALL_DIR "Install directory" "$DEFAULT_DIR"
case "$INSTALL_DIR" in
  "~") INSTALL_DIR="$HOME" ;;
  "~/"*) INSTALL_DIR="$HOME/${INSTALL_DIR#~/}" ;;
esac
[ -n "$INSTALL_DIR" ] || die "Install directory cannot be empty."
mkdir -p "$INSTALL_DIR" || die "Cannot create install directory: $INSTALL_DIR"
INSTALL_DIR="$(cd -- "$INSTALL_DIR" && pwd)"
ENV_FILE="$INSTALL_DIR/.env"
EXISTING=0
[ -f "$ENV_FILE" ] && EXISTING=1

compose() {
  ( cd "$INSTALL_DIR" && "${COMPOSE[@]}" --env-file "$ENV_FILE" -f "$INSTALL_DIR/docker-compose.yml" "$@" )
}

validate_port() {
  local port="$1"
  case "$port" in
    ''|*[!0-9]*) die "Port must be a number: $port" ;;
  esac
  [ "$port" -ge 1 ] && [ "$port" -le 65535 ] || die "Port must be between 1 and 65535: $port"
}

port_in_use() {
  local port="$1" hex file
  if command -v ss >/dev/null 2>&1; then
    local output
    output="$(ss -ltn 2>/dev/null || true)"
    if [ -n "$output" ]; then
      printf '%s\n' "$output" | awk -v p=":$port" 'NF >= 4 && substr($4, length($4) - length(p) + 1) == p { found = 1 } END { exit found ? 0 : 1 }'
      return
    fi
  fi
  if command -v lsof >/dev/null 2>&1; then
    if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
      return 0
    fi
    return 1
  fi
  hex="$(printf '%04X' "$port")"
  for file in /proc/net/tcp /proc/net/tcp6; do
    [ -r "$file" ] || continue
    if awk -v p=":$hex" 'NR > 1 && $4 == "0A" && substr($2, length($2) - length(p) + 1) == p { found = 1 } END { exit found ? 0 : 1 }' "$file"; then
      return 0
    fi
  done
  return 1
}

existing_hud_uses_port() {
  local port="$1" mapping=""
  [ -f "$INSTALL_DIR/docker-compose.yml" ] && [ -f "$ENV_FILE" ] || return 1
  while IFS= read -r mapping; do
    case "$mapping" in
      *":$port") return 0 ;;
    esac
  done < <(cd "$INSTALL_DIR" && "${COMPOSE[@]}" --env-file "$ENV_FILE" -f "$INSTALL_DIR/docker-compose.yml" port app 80 2>/dev/null || true)
  return 1
}

detect_country_code() {
  local code="" url
  if [ -n "${HUD_COUNTRY:-}" ]; then
    code="$(printf '%s' "$HUD_COUNTRY" | tr -d '[:space:]' | tr '[:lower:]' '[:upper:]')"
    case "$code" in
      [A-Z][A-Z]) printf '%s' "$code"; return 0 ;;
    esac
    return 1
  fi
  if [ -n "${HUD_GEO_URL:-}" ]; then
    code="$(curl -fsSL --connect-timeout 3 --max-time 6 "$HUD_GEO_URL" 2>/dev/null | tr -d '[:space:]' | tr '[:lower:]' '[:upper:]' || true)"
    case "$code" in
      [A-Z][A-Z]) printf '%s' "$code"; return 0 ;;
    esac
    return 1
  fi
  for url in "https://ipinfo.io/country" "https://ifconfig.co/country-iso"; do
    code="$(curl -fsSL --connect-timeout 3 --max-time 6 "$url" 2>/dev/null | tr -d '[:space:]' | tr '[:lower:]' '[:upper:]' || true)"
    case "$code" in
      [A-Z][A-Z]) printf '%s' "$code"; return 0 ;;
    esac
  done
  return 1
}

geofabrik_lookup() {
  local code="$1" index_url="${HUD_GEOFABRIK_INDEX_URL:-https://download.geofabrik.de/index-v1.json}"
  local record="" name="" pbf=""
  case "$code" in
    [A-Z][A-Z]) ;;
    *) return 1 ;;
  esac
  if [ "$code" = "FI" ]; then
    printf 'Finland\t%s\n' "$FINLAND_URL"
    return 0
  fi
  record="$(curl -fsSL --connect-timeout 5 --max-time 20 "$index_url" 2>/dev/null | grep -oE '"properties":\{"id":"[^"]+","name":"[^"]+"[^{]*"iso3166-1:alpha2":\[[^]]*"'"$code"'"[^]]*\][^{]*\{[^{]*"pbf":"[^"]+"' | head -n 1 || true)"
  [ -n "$record" ] || return 1
  name="$(printf '%s\n' "$record" | sed -n 's/^"properties":{"id":"[^"]*","name":"\([^"]*\)".*/\1/p')"
  pbf="$(printf '%s\n' "$record" | sed -n 's/.*"pbf":"\([^"]*\)".*/\1/p')"
  [ -n "$pbf" ] || return 1
  printf '%s\t%s\n' "${name:-$code}" "$pbf"
}

EXISTING_PORT="$(read_env_value HUD_PORT "$ENV_FILE")"
EXISTING_BIND="$(read_env_value HUD_BIND "$ENV_FILE")"
EXISTING_VERSION="$(read_env_value HUD_VERSION "$ENV_FILE")"
EXISTING_URL="$(read_env_value VALHALLA_TILE_URLS "$ENV_FILE")"
EXISTING_ELEVATION_RAW="$(read_env_value VALHALLA_BUILD_ELEVATION "$ENV_FILE")"
EXISTING_ADMINS_RAW="$(read_env_value VALHALLA_BUILD_ADMINS "$ENV_FILE")"
EXISTING_TIMEZONES_RAW="$(read_env_value VALHALLA_BUILD_TIME_ZONES "$ENV_FILE")"
[ -n "$EXISTING_ELEVATION_RAW" ] || EXISTING_ELEVATION_RAW="False"
[ -n "$EXISTING_ADMINS_RAW" ] || EXISTING_ADMINS_RAW="True"
[ -n "$EXISTING_TIMEZONES_RAW" ] || EXISTING_TIMEZONES_RAW="True"
EXISTING_ELEVATION="$(normalize_bool "$EXISTING_ELEVATION_RAW")"
EXISTING_ADMINS="$(normalize_bool "$EXISTING_ADMINS_RAW")"
EXISTING_TIMEZONES="$(normalize_bool "$EXISTING_TIMEZONES_RAW")"

PORT="${PORT_FLAG:-${HUD_PORT:-${EXISTING_PORT:-8080}}}"
BIND="${BIND_FLAG:-${HUD_BIND:-${EXISTING_BIND:-0.0.0.0}}}"
validate_port "$PORT"
case "$BIND" in
  ''|*[!0-9A-Za-z.:_-]*) die "Invalid bind address: $BIND" ;;
esac

ask PORT "HTTP port" "$PORT"
validate_port "$PORT"
while port_in_use "$PORT" && ! existing_hud_uses_port "$PORT"; do
  if [ "$ASSUME_YES" = "1" ]; then
    die "Port $PORT is already in use. Choose another with --port or HUD_PORT."
  fi
  warn "Port $PORT is already in use. Choose another port."
  ask PORT "HTTP port" "$PORT"
  validate_port "$PORT"
done
ask BIND "HTTP bind address (0.0.0.0 for LAN, 127.0.0.1 behind a proxy)" "$BIND"
case "$BIND" in
  ''|*[!0-9A-Za-z.:_-]*) die "Invalid bind address: $BIND" ;;
esac

APP_UPDATE_DEFAULT="${HUD_UPDATE_APP:-y}"
case "$APP_UPDATE_DEFAULT" in n|N|no|NO) APP_UPDATE_DEFAULT=n ;; *) APP_UPDATE_DEFAULT=y ;; esac
if [ "$EXISTING" = "1" ] && [ -f "$INSTALL_DIR/www/current/index.html" ]; then
  ask_yes_no UPDATE_APP "Update HUD app" "$APP_UPDATE_DEFAULT"
else
  UPDATE_APP=y
fi

APP_REF="${HUD_VERSION:-${EXISTING_VERSION:-$DEFAULT_APP_REF}}"
case "$APP_REF" in
  latest) APP_REF="$DEFAULT_APP_REF" ;;
esac
if [ "$UPDATE_APP" = "y" ]; then
  ask APP_REF "HUD version (release tag or branch)" "$APP_REF"
  case "$APP_REF" in
    ''|*[!0-9A-Za-z._/-]*) die "Invalid HUD version/ref: $APP_REF" ;;
  esac
fi

TILES_PRESENT=0
[ -f "$INSTALL_DIR/valhalla/valhalla_tiles.tar" ] && TILES_PRESENT=1

if [ "$WITH_ROUTING" = "True" ]; then
SUGGESTED_NAME="Finland"
SUGGESTED_URL="$FINLAND_URL"
DETECTED_COUNTRY=""
if [ -n "${VALHALLA_TILE_URLS:-}" ]; then
  if [ "$VALHALLA_TILE_URLS" = "$FINLAND_URL" ]; then
    DATA_DEFAULT=1
  else
    DATA_DEFAULT=2
  fi
elif [ "$EXISTING" = "1" ] && [ "$TILES_PRESENT" = "1" ]; then
  DATA_DEFAULT=3
else
  DATA_DEFAULT=1
  DETECTED_COUNTRY="$(detect_country_code || true)"
  if [ -n "$DETECTED_COUNTRY" ]; then
    detected_lookup="$(geofabrik_lookup "$DETECTED_COUNTRY" || true)"
    if [ -n "$detected_lookup" ]; then
      SUGGESTED_NAME="${detected_lookup%%$'\t'*}"
      SUGGESTED_URL="${detected_lookup#*$'\t'}"
    else
      warn "Could not resolve Geofabrik map data for detected country $DETECTED_COUNTRY; suggesting Finland."
      DETECTED_COUNTRY=""
    fi
  fi
fi

if [ "$ASSUME_YES" = "1" ]; then
  DATA_CHOICE="$DATA_DEFAULT"
else
  MAP_OPTION="$SUGGESTED_NAME"
  if [ -n "$DETECTED_COUNTRY" ]; then
    MAP_OPTION="$SUGGESTED_NAME (detected $DETECTED_COUNTRY)"
  fi
  cat <<EOF
Valhalla map data:
  1) $MAP_OPTION (Geofabrik: $SUGGESTED_URL)
  2) Custom PBF URL(s)
  3) Keep existing tiles (no download)
EOF
  read -r -p "Select [1/2/3] [default $DATA_DEFAULT]: " DATA_CHOICE || DATA_CHOICE=""
  DATA_CHOICE="${DATA_CHOICE:-$DATA_DEFAULT}"
fi

case "$DATA_CHOICE" in
  1) TILE_URLS="$SUGGESTED_URL" ;;
  2)
    TILE_URLS="${VALHALLA_TILE_URLS:-${EXISTING_URL:-$SUGGESTED_URL}}"
    ask TILE_URLS "PBF URL(s), space-separated" "$TILE_URLS"
    [ -n "$TILE_URLS" ] || die "At least one PBF URL is required."
    for url in $TILE_URLS; do
      case "$url" in
        http://*|https://*) ;;
        *) die "Invalid PBF URL: $url" ;;
      esac
    done
    ;;
  3)
    [ "$TILES_PRESENT" = "1" ] || die "No existing Valhalla tiles found in $INSTALL_DIR/valhalla. Choose 1 or 2."
    TILE_URLS=""
    ;;
  *) die "Invalid map data selection: $DATA_CHOICE" ;;
esac

REBUILD_TILES=0
REDOWNLOAD_DATA=0
if [ "$DATA_CHOICE" != "3" ]; then
  if [ "$TILE_URLS" != "$EXISTING_URL" ]; then
    REBUILD_TILES=1
    REDOWNLOAD_DATA=1
    if [ "$EXISTING" = "1" ]; then
      log "Map data source changed; cached Valhalla tiles will be rebuilt."
    fi
  elif [ "$EXISTING" = "1" ] && [ "$TILES_PRESENT" = "1" ]; then
    ask_yes_no REFRESH_DATA "Re-download map data and rebuild routing tiles now" "n"
    if [ "$REFRESH_DATA" = "y" ]; then
      REBUILD_TILES=1
      REDOWNLOAD_DATA=1
    fi
  fi

  if [ "${VALHALLA_BUILD_ELEVATION+x}" = x ]; then
    DEFAULT_ELEVATION="$(normalize_bool "$VALHALLA_BUILD_ELEVATION")"
  else
    DEFAULT_ELEVATION="$EXISTING_ELEVATION"
  fi
  if [ "${VALHALLA_BUILD_ADMINS+x}" = x ]; then
    DEFAULT_ADMINS="$(normalize_bool "$VALHALLA_BUILD_ADMINS")"
  else
    DEFAULT_ADMINS="$EXISTING_ADMINS"
  fi
  if [ "${VALHALLA_BUILD_TIME_ZONES+x}" = x ]; then
    DEFAULT_TIMEZONES="$(normalize_bool "$VALHALLA_BUILD_TIME_ZONES")"
  else
    DEFAULT_TIMEZONES="$EXISTING_TIMEZONES"
  fi

  log "Valhalla build options"
  ask_yes_no BUILD_ELEVATION_YN "Build elevation data (slower, larger)" "$(bool_to_yn "$DEFAULT_ELEVATION")"
  ask_yes_no BUILD_ADMINS_YN "Build admin database (driving side, borders)" "$(bool_to_yn "$DEFAULT_ADMINS")"
  ask_yes_no BUILD_TIMEZONES_YN "Build timezone database" "$(bool_to_yn "$DEFAULT_TIMEZONES")"
  BUILD_ELEVATION="$(normalize_bool "$BUILD_ELEVATION_YN")"
  BUILD_ADMINS="$(normalize_bool "$BUILD_ADMINS_YN")"
  BUILD_TIMEZONES="$(normalize_bool "$BUILD_TIMEZONES_YN")"

  if [ "$EXISTING" = "1" ] && { [ "$BUILD_ELEVATION" != "$EXISTING_ELEVATION" ] || [ "$BUILD_ADMINS" != "$EXISTING_ADMINS" ] || [ "$BUILD_TIMEZONES" != "$EXISTING_TIMEZONES" ]; }; then
    REBUILD_TILES=1
    log "Valhalla build options changed; routing tiles will be rebuilt."
  fi
else
  BUILD_ELEVATION="$EXISTING_ELEVATION"
  BUILD_ADMINS="$EXISTING_ADMINS"
  BUILD_TIMEZONES="$EXISTING_TIMEZONES"
fi
else
  TILE_URLS=""
  BUILD_ELEVATION="$EXISTING_ELEVATION"
  BUILD_ADMINS="$EXISTING_ADMINS"
  BUILD_TIMEZONES="$EXISTING_TIMEZONES"
  REBUILD_TILES=0
  REDOWNLOAD_DATA=0
fi

IMAGES_DEFAULT="${HUD_UPDATE_IMAGES:-y}"
case "$IMAGES_DEFAULT" in n|N|no|NO) IMAGES_DEFAULT=n ;; *) IMAGES_DEFAULT=y ;; esac
if [ "$WITH_ROUTING" = "True" ]; then
  IMAGES_PROMPT="Update server container images (nginx and Valhalla)"
else
  IMAGES_PROMPT="Update HUD web server container image (nginx)"
fi
if [ "$EXISTING" = "1" ]; then
  ask_yes_no UPDATE_IMAGES "$IMAGES_PROMPT" "$IMAGES_DEFAULT"
else
  UPDATE_IMAGES="$IMAGES_DEFAULT"
fi

download_file() {
  local url="$1" dest="$2"
  curl -fL --retry 3 --retry-delay 2 --connect-timeout 15 --max-time 900 -o "$dest" "$url"
}

resolve_app_url() {
  local requested="$1" candidate="$1" tried_v=0 api json="" url="" branch_api=""
  if [ -n "${HUD_ASSET_URL:-}" ]; then
    printf '%s' "$HUD_ASSET_URL"
    return
  fi
  case "$requested" in
    */*)
      printf '%s/%s/archive/refs/heads/%s.tar.gz' "$ARCHIVE_BASE" "$REPO" "$requested"
      return
      ;;
  esac
  if [ "$requested" = "latest" ]; then
    api="${API_BASE}/repos/${REPO}/releases/latest"
    json="$(curl -fsSL --max-time 20 -H 'Accept: application/vnd.github+json' "$api" 2>/dev/null || true)"
    if [ -n "$json" ]; then
      url="$(printf '%s\n' "$json" | sed -n 's/.*"browser_download_url": *"\([^"]*hud-[^"]*\.tar\.gz\)".*/\1/p' | head -n 1 || true)"
    fi
    if [ -n "$url" ]; then
      printf '%s' "$url"
    else
      printf '%s' "${ARCHIVE_BASE}/${REPO}/archive/refs/heads/main.tar.gz"
    fi
    return
  fi
  while :; do
    api="${API_BASE}/repos/${REPO}/releases/tags/${candidate}"
    json="$(curl -fsSL --max-time 20 -H 'Accept: application/vnd.github+json' "$api" 2>/dev/null || true)"
    if [ -n "$json" ]; then
      url="$(printf '%s\n' "$json" | sed -n 's/.*"browser_download_url": *"\([^"]*hud-[^"]*\.tar\.gz\)".*/\1/p' | head -n 1 || true)"
    fi
    if [ -n "$url" ]; then
      printf '%s' "$url"
      return
    fi
    if [ "${candidate#v}" = "$candidate" ] && [ "$tried_v" = "0" ]; then
      candidate="v${candidate}"
      tried_v=1
      continue
    fi
    break
  done
  branch_api="${API_BASE}/repos/${REPO}/branches/${requested}"
  if curl -fsSL --max-time 20 -H 'Accept: application/vnd.github+json' "$branch_api" >/dev/null 2>&1; then
    printf '%s' "${ARCHIVE_BASE}/${REPO}/archive/refs/heads/${requested}.tar.gz"
    return
  fi
  printf '%s' "${ARCHIVE_BASE}/${REPO}/archive/refs/tags/${candidate}.tar.gz"
}

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

deploy_app() {
  local ref="$1" url archive extract src timestamp dest version
  log "Resolving HUD app ($ref)..."
  url="$(resolve_app_url "$ref")"
  [ -n "$url" ] || die "Could not resolve a HUD download URL."
  log "Downloading HUD: $url"
  archive="$WORK_DIR/hud.tar.gz"
  download_file "$url" "$archive" || die "Failed to download HUD app."
  tar -tzf "$archive" >/dev/null 2>&1 || die "Downloaded HUD file is not a valid tar.gz archive."
  extract="$WORK_DIR/extract"
  mkdir -p "$extract"
  tar -xzf "$archive" -C "$extract" || die "Failed to extract HUD archive."
  src="$(find "$extract" -maxdepth 3 -type f -name index.html -print -quit)"
  [ -n "$src" ] || die "Downloaded HUD archive does not contain index.html."
  src="$(dirname -- "$src")"
  timestamp="$(date -u +%Y%m%d%H%M%S)"
  dest="$INSTALL_DIR/www/releases/$timestamp"
  mkdir -p "$dest"
  cp -a "$src/." "$dest/"
  ln -sfn "releases/$timestamp" "$INSTALL_DIR/www/current.next"
  mv -Tf "$INSTALL_DIR/www/current.next" "$INSTALL_DIR/www/current"
  version=""
  if [ -f "$dest/VERSION" ]; then
    version="$(tr -d '[:space:]' < "$dest/VERSION")"
  fi
  log "HUD installed${version:+ (version $version)}."

  local releases=()
  mapfile -t releases < <(find "$INSTALL_DIR/www/releases" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
  if [ "${#releases[@]}" -gt 2 ]; then
    local i
    for ((i = 0; i < ${#releases[@]} - 2; i++)); do
      rm -rf -- "$INSTALL_DIR/www/releases/${releases[$i]}"
    done
  fi
}

mkdir -p "$INSTALL_DIR/www/releases"
if [ "$WITH_ROUTING" = "True" ]; then
  mkdir -p "$INSTALL_DIR/valhalla"
fi
if [ "$UPDATE_APP" = "y" ]; then
  deploy_app "$APP_REF"
else
  log "Keeping existing HUD app."
fi

log "Writing server configuration"
{
  cat <<'NGINX'
server {
    listen 80;
    server_name _;
    root /usr/share/nginx/html/current;
    index index.html;

    location = /healthz {
        access_log off;
        add_header Content-Type text/plain;
        return 200 "ok\n";
    }
NGINX
  if [ "$WITH_ROUTING" = "True" ]; then
    cat <<'NGINX'

    location /valhalla/ {
        proxy_pass http://valhalla:8002/;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 60s;
    }
NGINX
  fi
  cat <<'NGINX'

    location / {
        try_files $uri $uri/ =404;
    }
}
NGINX
} > "$INSTALL_DIR/nginx.conf"

{
  cat <<'COMPOSE'
services:
  app:
    image: nginx:1.27-alpine
    restart: unless-stopped
COMPOSE
  if [ "$WITH_ROUTING" = "True" ]; then
    cat <<'COMPOSE'
    depends_on:
      - valhalla
COMPOSE
  fi
  cat <<'COMPOSE'
    ports:
      - "${HUD_BIND:-0.0.0.0}:${HUD_PORT:-8080}:80"
    volumes:
      - ./www:/usr/share/nginx/html:ro
      - ./nginx.conf:/etc/nginx/conf.d/default.conf:ro
COMPOSE
  if [ "$WITH_ROUTING" = "True" ]; then
    cat <<'COMPOSE'

  valhalla:
    image: ghcr.io/valhalla/valhalla-scripted:latest
    restart: unless-stopped
    environment:
      tile_urls: "${VALHALLA_TILE_URLS:-}"
      use_tiles_ignore_pbf: "True"
      build_elevation: "${VALHALLA_BUILD_ELEVATION:-False}"
      build_admins: "${VALHALLA_BUILD_ADMINS:-True}"
      build_time_zones: "${VALHALLA_BUILD_TIME_ZONES:-True}"
    volumes:
      - ./valhalla:/custom_files
COMPOSE
  fi
} > "$INSTALL_DIR/docker-compose.yml"

{
  printf 'HUD_ROUTING=%s\n' "$WITH_ROUTING"
  printf 'HUD_PORT=%s\n' "$PORT"
  printf 'HUD_BIND=%s\n' "$BIND"
  printf 'HUD_VERSION=%s\n' "$APP_REF"
  if [ "$WITH_ROUTING" = "True" ]; then
    printf 'VALHALLA_TILE_URLS="%s"\n' "$TILE_URLS"
    printf 'VALHALLA_BUILD_ELEVATION=%s\n' "$BUILD_ELEVATION"
    printf 'VALHALLA_BUILD_ADMINS=%s\n' "$BUILD_ADMINS"
    printf 'VALHALLA_BUILD_TIME_ZONES=%s\n' "$BUILD_TIMEZONES"
  fi
} > "$ENV_FILE.tmp"
mv -f "$ENV_FILE.tmp" "$ENV_FILE"

if [ -n "$SCRIPT_PATH" ] && [ -f "$SCRIPT_PATH" ]; then
  if [ "$(cd -- "$(dirname -- "$SCRIPT_PATH")" >/dev/null 2>&1 && pwd)/$(basename -- "$SCRIPT_PATH")" != "$INSTALL_DIR/install.sh" ]; then
    cp "$SCRIPT_PATH" "$INSTALL_DIR/install.sh" 2>/dev/null || true
    chmod +x "$INSTALL_DIR/install.sh" 2>/dev/null || true
  fi
elif [ -n "${BASH_EXECUTION_STRING:-}" ]; then
  printf '%s\n' "$BASH_EXECUTION_STRING" > "$INSTALL_DIR/install.sh" 2>/dev/null || true
  chmod +x "$INSTALL_DIR/install.sh" 2>/dev/null || true
fi

if [ "$REBUILD_TILES" = "1" ] || [ "$REDOWNLOAD_DATA" = "1" ]; then
  log "Preparing Valhalla data for rebuild"
  compose stop valhalla >/dev/null 2>&1 || true
  rm -rf -- "$INSTALL_DIR/valhalla/valhalla_tiles" \
           "$INSTALL_DIR/valhalla/valhalla_tiles.tar" \
           "$INSTALL_DIR/valhalla/.file_hashes.txt"
  if [ "$REDOWNLOAD_DATA" = "1" ]; then
    find "$INSTALL_DIR/valhalla" -maxdepth 1 -type f -name '*.pbf' -delete
  fi
fi

log "Validating Compose configuration"
compose config -q

if [ "$UPDATE_IMAGES" = "y" ]; then
  log "Pulling container images"
  compose pull
fi

log "Starting services"
compose up -d --remove-orphans --force-recreate

case "$BIND" in
  0.0.0.0|'') PROBE_HOST="127.0.0.1" ;;
  ::) PROBE_HOST="[::1]" ;;
  *) PROBE_HOST="$BIND" ;;
esac
BASE_URL="http://${PROBE_HOST}:${PORT}"

wait_url() {
  local url="$1" name="$2" timeout="$3" interval=5 elapsed=0
  log "Waiting for $name..."
  while [ "$elapsed" -lt "$timeout" ]; do
    if curl -fsS --max-time 5 "$url" >/dev/null 2>&1; then
      log "$name is ready."
      return 0
    fi
    sleep "$interval"
    elapsed=$((elapsed + interval))
    if [ $((elapsed % 30)) -eq 0 ]; then
      printf '  still waiting for %s (%ss)...\n' "$name" "$elapsed"
    fi
  done
  return 1
}

if ! wait_url "${BASE_URL}/healthz" "HUD web app" 60; then
  compose logs --tail=50 app >&2 || true
  die "HUD web app did not become ready."
fi

if [ "$WITH_ROUTING" = "True" ]; then
  VALHALLA_WAIT_SECONDS="${VALHALLA_WAIT_SECONDS:-3600}"
  case "$VALHALLA_WAIT_SECONDS" in
    ''|*[!0-9]*) die "VALHALLA_WAIT_SECONDS must be a number" ;;
  esac
  if ! wait_url "${BASE_URL}/valhalla/status" "Valhalla routing server" "$VALHALLA_WAIT_SECONDS"; then
    compose logs --tail=80 valhalla >&2 || true
    die "Valhalla did not become ready within ${VALHALLA_WAIT_SECONDS}s. Check: cd $INSTALL_DIR && docker compose logs valhalla"
  fi
fi

log "HUD is ready"
printf '  App URL:      %s/\n' "$BASE_URL"
if [ "$WITH_ROUTING" = "True" ]; then
  printf '  Route API:    %s/valhalla/route\n' "$BASE_URL"
else
  printf '  Routing:      not installed (configure an external Valhalla server in Settings)\n'
fi
printf '  Install dir:  %s\n' "$INSTALL_DIR"
if [ -x "$INSTALL_DIR/install.sh" ]; then
  printf '  Rerun update: %s/install.sh\n' "$INSTALL_DIR"
else
  printf '  Rerun update: run the same installer one-liner again\n'
fi
printf '\nNote: browser geolocation requires HTTPS (or localhost). Put an HTTPS reverse proxy in front of this port for phone use.\n'
