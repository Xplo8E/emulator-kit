#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"

if ! command -v avdmanager >/dev/null 2>&1; then
  if [[ -x "$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager" ]]; then
    export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
  elif [[ -x "$ANDROID_HOME/cmdline-tools/bin/avdmanager" ]]; then
    export PATH="$ANDROID_HOME/cmdline-tools/bin:$PATH"
  fi
fi
if ! command -v avdmanager >/dev/null 2>&1; then
  echo "[ERR] avdmanager not found in PATH."
  exit 1
fi

if ! command -v emulator >/dev/null 2>&1; then
  echo "[ERR] emulator binary not found in PATH."
  exit 1
fi

if avdmanager list avd | grep -q "Name: $AVD_NAME"; then
  echo "[INFO] AVD '$AVD_NAME' already exists."
else
  echo "[INFO] Creating AVD '$AVD_NAME'..."
  echo "no" | avdmanager create avd -n "$AVD_NAME" -d "$DEVICE_PROFILE" -k "$SYS_IMG"
  echo "[OK] AVD created."
fi

echo "[INFO] Available AVDs:"
emulator -list-avds
