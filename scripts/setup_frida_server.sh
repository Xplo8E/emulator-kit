#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"

SERIAL="${1:-emulator-5554}"
REMOTE_BIN="/data/local/tmp/frida-server"
REMOTE_LOG="/data/local/tmp/frida-server.log"
ROOT_WRAPPER=""

pick_root_wrapper() {
  # Try adbd-root first (works on many emulator images)
  adb -s "$SERIAL" root >/dev/null 2>&1 || true
  sleep 1
  if adb -s "$SERIAL" shell "id" 2>/dev/null | tr -d '\r' | grep -q "uid=0(root)"; then
    ROOT_WRAPPER="sh -c"
    return 0
  fi

  # Fallback to su variants
  if adb -s "$SERIAL" shell "su 0 id" 2>/dev/null | tr -d '\r' | grep -q "uid=0(root)"; then
    ROOT_WRAPPER="su 0 sh -c"
    return 0
  fi
  if adb -s "$SERIAL" shell "su root id" 2>/dev/null | tr -d '\r' | grep -q "uid=0(root)"; then
    ROOT_WRAPPER="su root sh -c"
    return 0
  fi
  if adb -s "$SERIAL" shell "su -c id" 2>/dev/null | tr -d '\r' | grep -q "uid=0(root)"; then
    ROOT_WRAPPER="su -c"
    return 0
  fi
  return 1
}

run_root_cmd() {
  local cmd="$1"
  adb -s "$SERIAL" shell "$ROOT_WRAPPER '$cmd'"
}

map_abi_to_frida_arch() {
  local abi="$1"
  case "$abi" in
    arm64-v8a|aarch64*) echo "android-arm64" ;;
    armeabi-v7a|armeabi|arm*) echo "android-arm" ;;
    x86_64) echo "android-x86_64" ;;
    x86) echo "android-x86" ;;
    *)
      echo "[ERR] Unsupported ABI for frida-server mapping: $abi" >&2
      return 1
      ;;
  esac
}

echo "[INFO] Preparing Frida server on $SERIAL ..."
adb -s "$SERIAL" wait-for-device

if ! pick_root_wrapper; then
  echo "[ERR] Could not obtain root command wrapper (adb root/su)."
  exit 1
fi
echo "[INFO] Using root wrapper: $ROOT_WRAPPER"

ABI="$(adb -s "$SERIAL" shell getprop ro.product.cpu.abi | tr -d '\r\n')"
if [[ -z "$ABI" ]]; then
  echo "[ERR] Failed to detect device ABI."
  exit 1
fi

FRIDA_ARCH="$(map_abi_to_frida_arch "$ABI")"
FRIDA_XZ="frida-server-${FRIDA_VERSION}-${FRIDA_ARCH}.xz"
FRIDA_BIN="frida-server-${FRIDA_VERSION}-${FRIDA_ARCH}"
FRIDA_URL="https://github.com/frida/frida/releases/download/${FRIDA_VERSION}/${FRIDA_XZ}"

mkdir -p "$FRIDA_CACHE_DIR"

if [[ ! -f "$FRIDA_CACHE_DIR/$FRIDA_XZ" ]]; then
  echo "[INFO] Downloading $FRIDA_XZ ..."
  curl -fL "$FRIDA_URL" -o "$FRIDA_CACHE_DIR/$FRIDA_XZ"
else
  echo "[INFO] Using cached archive: $FRIDA_CACHE_DIR/$FRIDA_XZ"
fi

if [[ ! -f "$FRIDA_CACHE_DIR/$FRIDA_BIN" ]]; then
  echo "[INFO] Extracting frida-server binary ..."
  xz -dc "$FRIDA_CACHE_DIR/$FRIDA_XZ" > "$FRIDA_CACHE_DIR/$FRIDA_BIN"
  chmod +x "$FRIDA_CACHE_DIR/$FRIDA_BIN"
fi

echo "[INFO] Pushing frida-server to device ..."
adb -s "$SERIAL" push "$FRIDA_CACHE_DIR/$FRIDA_BIN" "$REMOTE_BIN" >/dev/null

if ! run_root_cmd "chmod 755 $REMOTE_BIN" >/dev/null 2>&1; then
  echo "[ERR] Unable to set execute permission on $REMOTE_BIN"
  exit 1
fi

echo "[INFO] Restarting frida-server ..."
run_root_cmd "pkill -f frida-server || true" >/dev/null 2>&1 || true
run_root_cmd "rm -f $REMOTE_LOG" >/dev/null 2>&1 || true
if ! run_root_cmd "$REMOTE_BIN >$REMOTE_LOG 2>&1 &" >/dev/null 2>&1; then
  echo "[ERR] Failed to start frida-server as root."
  exit 1
fi

sleep 1
if run_root_cmd "pidof frida-server >/dev/null 2>&1" >/dev/null 2>&1; then
  echo "[OK] Frida server is running on $SERIAL"
  echo "[INFO] Log file: $REMOTE_LOG"
else
  echo "[ERR] frida-server did not start."
  echo "[INFO] Check logs: adb -s $SERIAL shell cat $REMOTE_LOG"
  exit 1
fi

if command -v frida-ps >/dev/null 2>&1; then
  echo "[INFO] Host frida-tools detected. Quick connectivity check:"
  frida-ps -U | head -n 5 || true
else
  echo "[INFO] frida-tools not found on host (optional)."
fi
