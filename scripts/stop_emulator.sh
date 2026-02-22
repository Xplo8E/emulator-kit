#!/usr/bin/env bash
set -euo pipefail

SERIAL="${1:-emulator-5554}"

echo "[INFO] Stopping emulator $SERIAL..."
adb -s "$SERIAL" emu kill
echo "[OK] Stop command sent."

