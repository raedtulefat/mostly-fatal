#!/usr/bin/env bash
set -euo pipefail

export PATH="$(cd "$(dirname "$0")/../.." && pwd)/.sdk/flutter/bin:$PATH"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
API_SERVER="${ROOT_DIR}/server/kanban_note_server.js"
FLUTTER_SCRIPT="${ROOT_DIR}/tool/flutter_run_offline.sh"

BRIDGE_HOST="127.0.0.1"
BRIDGE_PORT="${BRIDGE_PORT:-8790}"
API_HOST="127.0.0.1"
API_PORT="${API_PORT:-8787}"

BRIDGE_PID=""
API_PID=""
BRIDGE_DIR=""

require_cmd() {
  local cmd="$1"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
}

detect_device_id() {
  local args=("$@")
  local i

  for ((i = 0; i < ${#args[@]}; i++)); do
    if [[ "${args[$i]}" == "-d" && $((i + 1)) -lt ${#args[@]} ]]; then
      echo "${args[$((i + 1))]}"
      return 0
    fi

    if [[ "${args[$i]}" == --device-id=* ]]; then
      echo "${args[$i]#--device-id=}"
      return 0
    fi
  done

  echo ""
}

should_start_bridge() {
  local device_id="$1"

  if [[ "${FORCE_BRIDGE:-}" == "1" ]]; then
    return 0
  fi

  case "$device_id" in
    chrome|web-server|linux)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

resolve_bridge_dir() {
  if [[ -n "${PI_BRIDGE_DIR:-}" && -d "${PI_BRIDGE_DIR}" ]]; then
    echo "${PI_BRIDGE_DIR}"
    return 0
  fi

  local candidates=(
    "${ROOT_DIR}/pi/harness/services/pi-bridge"
    "${HOME}/Code/pi/harness/services/pi-bridge"
  )

  local candidate
  for candidate in "${candidates[@]}"; do
    if [[ -d "$candidate" ]]; then
      echo "$candidate"
      return 0
    fi
  done

  echo ""
}

wait_for_http() {
  local url="$1"
  local label="$2"

  for _ in {1..40}; do
    if curl -sS "$url" >/dev/null 2>&1; then
      echo "✓ $label is reachable at $url"
      return 0
    fi
    sleep 0.5
  done

  echo "Timed out waiting for $label at $url" >&2
  return 1
}

cleanup() {
  set +e
  if [[ -n "$API_PID" ]]; then
    kill "$API_PID" >/dev/null 2>&1 || true
  fi
  if [[ -n "$BRIDGE_PID" ]]; then
    kill "$BRIDGE_PID" >/dev/null 2>&1 || true
  fi
}

trap cleanup EXIT INT TERM

require_cmd flutter

if [[ ! -f "$FLUTTER_SCRIPT" ]]; then
  echo "Flutter runner script not found: $FLUTTER_SCRIPT" >&2
  exit 1
fi

device_id="$(detect_device_id "$@")"

if ! should_start_bridge "$device_id"; then
  echo "Bridge startup skipped (device='${device_id:-default}'). Running Flutter only."
  "$FLUTTER_SCRIPT" "$@"
  exit $?
fi

require_cmd node
require_cmd npm
require_cmd curl

if [[ ! -f "$API_SERVER" ]]; then
  echo "API wrapper server not found: $API_SERVER" >&2
  exit 1
fi

BRIDGE_DIR="$(resolve_bridge_dir)"
if [[ -z "$BRIDGE_DIR" ]]; then
  echo "pi-bridge directory not found." >&2
  echo "Set PI_BRIDGE_DIR or initialize submodule:" >&2
  echo "  git submodule update --init --recursive" >&2
  exit 1
fi

if [[ ! -d "$BRIDGE_DIR/node_modules" ]]; then
  echo "Installing pi-bridge dependencies..."
  (cd "$BRIDGE_DIR" && npm install)
fi

echo "Starting pi-bridge on ${BRIDGE_HOST}:${BRIDGE_PORT} from $BRIDGE_DIR ..."
(
  cd "$BRIDGE_DIR"
  HOST="$BRIDGE_HOST" PORT="$BRIDGE_PORT" npm run dev
) &
BRIDGE_PID=$!

wait_for_http "http://${BRIDGE_HOST}:${BRIDGE_PORT}/health/live" "pi-bridge"

echo "Starting Mostly Fatal API wrapper on ${API_HOST}:${API_PORT} ..."
(
  cd "$ROOT_DIR"
  HOST="$API_HOST" PORT="$API_PORT" PI_BRIDGE_HOST="$BRIDGE_HOST" PI_BRIDGE_PORT="$BRIDGE_PORT" node "$API_SERVER"
) &
API_PID=$!

wait_for_http "http://${API_HOST}:${API_PORT}/api/kanban-note" "api wrapper"

echo "Launching Flutter app..."
"$FLUTTER_SCRIPT" "$@"
