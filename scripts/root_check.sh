#!/usr/bin/env bash
set -euo pipefail

SERIAL="${1:-emulator-5554}"

run_root_cmd() {
  local cmd="$1"
  adb -s "$SERIAL" shell "su 0 sh -c '$cmd'" >/tmp/root_cmd_out.$$ 2>&1 && {
    cat /tmp/root_cmd_out.$$
    rm -f /tmp/root_cmd_out.$$
    return 0
  }
  adb -s "$SERIAL" shell "su root sh -c '$cmd'" >/tmp/root_cmd_out.$$ 2>&1 && {
    cat /tmp/root_cmd_out.$$
    rm -f /tmp/root_cmd_out.$$
    return 0
  }
  adb -s "$SERIAL" shell "su -c '$cmd'" >/tmp/root_cmd_out.$$ 2>&1 && {
    cat /tmp/root_cmd_out.$$
    rm -f /tmp/root_cmd_out.$$
    return 0
  }
  adb -s "$SERIAL" shell "$cmd" >/tmp/root_cmd_out.$$ 2>&1 && {
    cat /tmp/root_cmd_out.$$
    rm -f /tmp/root_cmd_out.$$
    return 0
  }
  cat /tmp/root_cmd_out.$$ || true
  rm -f /tmp/root_cmd_out.$$
  return 1
}

echo "[INFO] Checking root capabilities on $SERIAL..."
echo

echo "[STEP] adb root"
if adb -s "$SERIAL" root >/tmp/adb_root_out.$$ 2>&1; then
  cat /tmp/adb_root_out.$$
else
  cat /tmp/adb_root_out.$$
fi
rm -f /tmp/adb_root_out.$$
echo

echo "[STEP] adb shell id"
adb -s "$SERIAL" shell id || true
echo

echo "[STEP] adb shell su -c id"
adb -s "$SERIAL" shell 'su -c id' || true
echo

echo "[STEP] adb shell su 0 id"
adb -s "$SERIAL" shell 'su 0 id' || true
echo

echo "[STEP] Filesystem write test under /data/local/tmp"
if run_root_cmd "echo test_root_ok > /data/local/tmp/root_check.txt && ls -l /data/local/tmp/root_check.txt && rm -f /data/local/tmp/root_check.txt"; then
  echo "[OK] root filesystem write test passed."
else
  echo "[ERR] root filesystem write test failed."
fi
