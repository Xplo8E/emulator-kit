#!/usr/bin/env bash
set -euo pipefail

SERIAL="${1:-emulator-5554}"
TIMEOUT="${TIMEOUT:-300}"
SLEEP_SECS=3

echo "[INFO] Waiting for $SERIAL to boot (timeout: ${TIMEOUT}s)..."

start_ts="$(date +%s)"
adb -s "$SERIAL" wait-for-device

while true; do
  boot="$(adb -s "$SERIAL" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' | tr -d '\n')"
  if [[ "$boot" == "1" ]]; then
    echo "[OK] $SERIAL boot completed."
    exit 0
  fi
  now_ts="$(date +%s)"
  if (( now_ts - start_ts > TIMEOUT )); then
    echo "[ERR] Timeout waiting for boot."
    exit 1
  fi
  sleep "$SLEEP_SECS"
done

