#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"

PORTS="${PORTS:-5554,5555}"
READ_ONLY="${READ_ONLY:-0}"
EXTRA_ARGS="${EXTRA_ARGS:-}"
DISABLE_FRIDA_AUTOSTART="${DISABLE_FRIDA_AUTOSTART:-0}"
SERIAL="emulator-${PORTS%%,*}"
EMU_PID=""

if ! command -v emulator >/dev/null 2>&1; then
  echo "[ERR] emulator binary not found in PATH."
  exit 1
fi

RO_FLAG=""
if [[ "$READ_ONLY" == "1" ]]; then
  RO_FLAG="-read-only"
fi

echo "[INFO] Launching AVD '$AVD_NAME' headless on ports $PORTS..."

cleanup() {
  if [[ -n "$EMU_PID" ]] && kill -0 "$EMU_PID" >/dev/null 2>&1; then
    echo "[INFO] Caught interrupt, stopping emulator process $EMU_PID ..."
    kill "$EMU_PID" >/dev/null 2>&1 || true
  fi
}
trap cleanup INT TERM

start_emulator() {
  emulator @"$AVD_NAME" -ports "$PORTS" -no-window -no-audio -no-boot-anim -skip-adb-auth $RO_FLAG $EXTRA_ARGS
}

if [[ "$DISABLE_FRIDA_AUTOSTART" != "1" ]]; then
  start_emulator &
  EMU_PID=$!
  "$SCRIPT_DIR/wait_boot.sh" "$SERIAL"
  "$SCRIPT_DIR/setup_frida_server.sh" "$SERIAL"
  if [[ "$ENABLE_TERMUX_AUTOSTART" == "1" ]]; then
    "$SCRIPT_DIR/setup_termux.sh" "$SERIAL"
  fi
  echo "[INFO] Emulator PID: $EMU_PID"
  wait "$EMU_PID"
else
  start_emulator
fi
