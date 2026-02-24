#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"

SERIAL="${1:-emulator-5554}"
TERMUX_PACKAGE_NAME="${TERMUX_PACKAGE_NAME:-com.termux}"
TERMUX_APK_PATH="${TERMUX_APK_PATH:-}"
TERMUX_APK_URL="${TERMUX_APK_URL:-}"
SKIP_TERMUX_PACKAGES="${SKIP_TERMUX_PACKAGES:-0}"
TERMUX_PREFIX="/data/data/${TERMUX_PACKAGE_NAME}/files/usr"

pick_termux_apk_url() {
  local release_json apk_url
  release_json="$(curl -fsSL "https://api.github.com/repos/termux/termux-app/releases/latest")"
  apk_url="$(printf '%s\n' "$release_json" | grep -Eo 'https://[^"]+termux-app_[^"]+_arm64-v8a\.apk' | head -n1 || true)"
  if [[ -n "$apk_url" ]]; then
    printf '%s\n' "$apk_url"
    return 0
  fi
  apk_url="$(printf '%s\n' "$release_json" | grep -Eo 'https://[^"]+termux-app_[^"]+_universal\.apk' | head -n1 || true)"
  if [[ -n "$apk_url" ]]; then
    printf '%s\n' "$apk_url"
    return 0
  fi
  return 1
}

is_termux_installed() {
  adb -s "$SERIAL" shell "pm path $TERMUX_PACKAGE_NAME" 2>/dev/null | tr -d '\r' | grep -q "^package:"
}

wait_for_termux_bootstrap() {
  local tries=45
  while (( tries > 0 )); do
    if adb -s "$SERIAL" shell "[ -x ${TERMUX_PREFIX}/bin/pkg ]" >/dev/null 2>&1; then
      return 0
    fi
    sleep 2
    tries=$((tries - 1))
  done
  return 1
}

get_termux_uid() {
  adb -s "$SERIAL" shell "dumpsys package ${TERMUX_PACKAGE_NAME} | grep -m1 userId=" 2>/dev/null \
    | tr -d '\r' | sed -E 's/.*userId=([0-9]+).*/\1/' | head -n1
}

run_as_termux_user() {
  local termux_uid="$1"
  local cmd="$2"
  adb -s "$SERIAL" shell "su ${termux_uid} sh -lc '$cmd'" >/tmp/termux_cmd_out.$$ 2>&1 && {
    cat /tmp/termux_cmd_out.$$
    rm -f /tmp/termux_cmd_out.$$
    return 0
  }
  adb -s "$SERIAL" shell "su ${termux_uid} -c '$cmd'" >/tmp/termux_cmd_out.$$ 2>&1 && {
    cat /tmp/termux_cmd_out.$$
    rm -f /tmp/termux_cmd_out.$$
    return 0
  }
  cat /tmp/termux_cmd_out.$$ || true
  rm -f /tmp/termux_cmd_out.$$
  return 1
}

echo "[INFO] Setting up Termux on $SERIAL ..."
adb -s "$SERIAL" wait-for-device

if ! is_termux_installed; then
  mkdir -p "$TERMUX_CACHE_DIR"
  apk_path=""

  if [[ -n "$TERMUX_APK_PATH" ]]; then
    if [[ ! -f "$TERMUX_APK_PATH" ]]; then
      echo "[ERR] TERMUX_APK_PATH does not exist: $TERMUX_APK_PATH"
      exit 1
    fi
    apk_path="$TERMUX_APK_PATH"
  else
    if [[ -z "$TERMUX_APK_URL" ]]; then
      echo "[INFO] Discovering latest Termux APK URL ..."
      if ! TERMUX_APK_URL="$(pick_termux_apk_url)"; then
        echo "[ERR] Failed to discover Termux APK URL automatically."
        echo "[INFO] Set TERMUX_APK_URL or TERMUX_APK_PATH and rerun."
        exit 1
      fi
    fi

    apk_name="$(basename "$TERMUX_APK_URL")"
    apk_path="$TERMUX_CACHE_DIR/$apk_name"
    if [[ ! -f "$apk_path" ]]; then
      echo "[INFO] Downloading $apk_name ..."
      curl -fL "$TERMUX_APK_URL" -o "$apk_path"
    else
      echo "[INFO] Using cached APK: $apk_path"
    fi
  fi

  echo "[INFO] Installing Termux APK ..."
  adb -s "$SERIAL" install -r "$apk_path"
else
  echo "[INFO] Termux is already installed."
fi

echo "[INFO] Launching Termux once for bootstrap ..."
adb -s "$SERIAL" shell "am start -n ${TERMUX_PACKAGE_NAME}/com.termux.app.TermuxActivity" >/dev/null 2>&1 \
  || adb -s "$SERIAL" shell "monkey -p ${TERMUX_PACKAGE_NAME} -c android.intent.category.LAUNCHER 1" >/dev/null 2>&1 \
  || true
sleep 2

if ! wait_for_termux_bootstrap; then
  echo "[ERR] Termux bootstrap did not complete in time."
  echo "[INFO] Open Termux manually once, wait for setup, then rerun this script."
  exit 1
fi

if [[ "$SKIP_TERMUX_PACKAGES" == "1" ]]; then
  echo "[OK] Termux app/bootstrap ready (package install skipped)."
  exit 0
fi

termux_uid="$(get_termux_uid)"
if [[ -z "$termux_uid" ]]; then
  echo "[ERR] Could not determine Termux app UID."
  exit 1
fi
echo "[INFO] Detected Termux UID: $termux_uid"

termux_cmd="
export PREFIX=${TERMUX_PREFIX};
export PATH=\${PREFIX}/bin:\${PATH};
yes | pkg update;
yes | pkg upgrade;
pkg install -y ${TERMUX_PACKAGES};
${TERMUX_PREFIX}/bin/g++ --version;
${TERMUX_PREFIX}/bin/clang --version;
"

echo "[INFO] Installing Termux toolchain packages: ${TERMUX_PACKAGES}"
if run_as_termux_user "$termux_uid" "$termux_cmd"; then
  echo "[OK] Termux toolchain is installed and ready."
else
  echo "[WRN] Automatic package bootstrap failed."
  echo "[INFO] Run these manually inside Termux app:"
  echo "       pkg update -y && pkg upgrade -y && pkg install -y ${TERMUX_PACKAGES}"
  exit 1
fi
