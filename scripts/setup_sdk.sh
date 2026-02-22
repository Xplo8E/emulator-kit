#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"

if ! command -v sdkmanager >/dev/null 2>&1; then
  if [[ -x "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" ]]; then
    export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
  elif [[ -x "$ANDROID_HOME/cmdline-tools/bin/sdkmanager" ]]; then
    export PATH="$ANDROID_HOME/cmdline-tools/bin:$PATH"
  fi
fi
if ! command -v sdkmanager >/dev/null 2>&1; then
  echo "[ERR] sdkmanager not found."
  echo "[INFO] Detected ANDROID_HOME=$ANDROID_HOME"
  echo "[INFO] Install Android 'Command-line Tools (latest)' from Android Studio SDK Manager."
  exit 1
fi

mkdir -p "$ANDROID_HOME"

echo "[INFO] Installing Android SDK components..."
yes | sdkmanager --licenses >/dev/null || true
yes | sdkmanager "platform-tools" "emulator" "platforms;android-30" "$SYS_IMG"

echo "[OK] SDK setup complete."
echo "[INFO] ANDROID_HOME=$ANDROID_HOME"
