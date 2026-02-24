#!/usr/bin/env bash
set -euo pipefail

SERIAL="${1:-emulator-5554}"
TERMUX_PACKAGE_NAME="${TERMUX_PACKAGE_NAME:-com.termux}"
TERMUX_PREFIX="/data/data/${TERMUX_PACKAGE_NAME}/files/usr"

echo "[INFO] Checking Termux support on $SERIAL ..."

if ! adb -s "$SERIAL" shell "pm path $TERMUX_PACKAGE_NAME" 2>/dev/null | tr -d '\r' | grep -q "^package:"; then
  echo "[ERR] Termux app is not installed."
  exit 1
fi

echo "[STEP] Termux package path"
adb -s "$SERIAL" shell "pm path $TERMUX_PACKAGE_NAME" | tr -d '\r'
echo

echo "[STEP] Bootstrap files"
if adb -s "$SERIAL" shell "[ -x ${TERMUX_PREFIX}/bin/pkg ]" >/dev/null 2>&1; then
  echo "[OK] pkg exists: ${TERMUX_PREFIX}/bin/pkg"
else
  echo "[ERR] pkg missing. Open Termux app once to finish bootstrap."
  exit 1
fi

echo
echo "[STEP] Toolchain binaries"
if adb -s "$SERIAL" shell "[ -x ${TERMUX_PREFIX}/bin/g++ ]" >/dev/null 2>&1; then
  adb -s "$SERIAL" shell "${TERMUX_PREFIX}/bin/g++ --version | head -n 1" | tr -d '\r'
else
  echo "[WRN] g++ not found at ${TERMUX_PREFIX}/bin/g++"
fi

if adb -s "$SERIAL" shell "[ -x ${TERMUX_PREFIX}/bin/clang ]" >/dev/null 2>&1; then
  adb -s "$SERIAL" shell "${TERMUX_PREFIX}/bin/clang --version | head -n 1" | tr -d '\r'
else
  echo "[WRN] clang not found at ${TERMUX_PREFIX}/bin/clang"
fi

echo
echo "[STEP] Root wrappers (for droidot-style commands)"
adb -s "$SERIAL" root >/dev/null 2>&1 || true
adb -s "$SERIAL" shell id | tr -d '\r'
adb -s "$SERIAL" shell 'su 0 id' 2>/dev/null | tr -d '\r' || true

echo
echo "[OK] Termux support check finished."
