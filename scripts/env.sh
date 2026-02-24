#!/usr/bin/env bash
set -euo pipefail

# Auto-detect Android SDK path (Android Studio defaults), fallback to legacy default.
if [[ -n "${ANDROID_HOME:-}" ]]; then
  _sdk_root="$ANDROID_HOME"
elif [[ -d "$HOME/Library/Android/sdk" ]]; then
  _sdk_root="$HOME/Library/Android/sdk"
elif [[ -d "$HOME/Android/Sdk" ]]; then
  _sdk_root="$HOME/Android/Sdk"
else
  _sdk_root="$HOME/android-sdk"
fi

export ANDROID_HOME="$_sdk_root"
export SDK="${SDK:-$ANDROID_HOME}"

# Emulator config defaults
export AVD_NAME="${AVD_NAME:-pixel_personal}"
export DEVICE_PROFILE="${DEVICE_PROFILE:-pixel_2_xl}"
export SYS_IMG="${SYS_IMG:-system-images;android-30;aosp_atd;arm64-v8a}"
export FRIDA_VERSION="${FRIDA_VERSION:-16.7.11}"
export FRIDA_CACHE_DIR="${FRIDA_CACHE_DIR:-$HOME/.cache/personal-emulator-kit/frida}"
export TERMUX_CACHE_DIR="${TERMUX_CACHE_DIR:-$HOME/.cache/personal-emulator-kit/termux}"
export TERMUX_PACKAGES="${TERMUX_PACKAGES:-clang lld make binutils patchelf python git}"
export ENABLE_TERMUX_AUTOSTART="${ENABLE_TERMUX_AUTOSTART:-0}"

# Update PATH for tools
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/cmdline-tools/bin:$ANDROID_HOME/tools/bin:$PATH"
