#!/usr/bin/env bash
# Boot a headless Android emulator from the Nix-provided SDK and run the
# Flutter integration tests against it. Expects to run inside `nix develop`.
#
# Based on nixpkgs androidenv + Flutter integration_test best practices:
# writable AVD home, software GPU, animations off, wait for boot_completed.
set -euo pipefail

AVD_NAME="pantry-ci"
PORT=5554

# The Nix store is read-only: AVDs must live in a writable directory.
export ANDROID_AVD_HOME="${ANDROID_AVD_HOME:-$HOME/.android/avd}"
export ANDROID_USER_HOME="${ANDROID_USER_HOME:-$HOME/.android}"
mkdir -p "$ANDROID_AVD_HOME"

AVDMANAGER=$(echo "$ANDROID_SDK_ROOT"/cmdline-tools/*/bin/avdmanager)

# Pick the oldest google_apis (non-playstore) x86_64 image: the lightest for
# software rendering in CI.
IMAGE_DIR=$(find -L "$ANDROID_SDK_ROOT/system-images" -mindepth 3 -maxdepth 3 -type d -path "*google_apis/x86_64" | sort -V | head -1)
API_LEVEL=$(basename "$(dirname "$(dirname "$IMAGE_DIR")")")
IMAGE_TYPE=$(basename "$(dirname "$IMAGE_DIR")")
PACKAGE="system-images;${API_LEVEL};${IMAGE_TYPE};x86_64"
echo "Using system image: $PACKAGE"

# Create (or recreate) the AVD.
"$AVDMANAGER" delete avd -n "$AVD_NAME" >/dev/null 2>&1 || true
"$AVDMANAGER" create avd -n "$AVD_NAME" -k "$PACKAGE" --force --device "pixel_6"

# Boot headless with software rendering (works without /dev/kvm).
emulator -avd "$AVD_NAME" -no-window -no-audio -no-boot-anim -memory 4096 \
  -gpu swiftshader_indirect -no-snapshot-save -port "$PORT" &
EMULATOR_PID=$!
trap 'kill $EMULATOR_PID 2>/dev/null || true' EXIT

echo "Waiting for emulator to boot..."
adb wait-for-device
for i in $(seq 1 60); do
  BOOTED=$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)
  if [ "$BOOTED" = "1" ]; then
    echo "Emulator booted after ~$((i * 5))s"
    break
  fi
  sleep 5
done
if [ "${BOOTED:-}" != "1" ]; then
  echo "Emulator failed to boot in time" >&2
  exit 1
fi
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell settings put global animator_duration_scale 0
adb shell svc wifi disable || true

flutter pub get --no-example
echo "Running integration tests on emulator-$PORT..."
flutter test integration_test -d "emulator-$PORT" --concurrency=1
