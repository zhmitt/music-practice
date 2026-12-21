#!/usr/bin/env bash

set -euo pipefail

run_platform_tests=false
if [[ "${1:-}" == "--platform-tests" ]]; then
  run_platform_tests=true
elif [[ $# -gt 0 ]]; then
  echo "usage: workflow/scripts/native-verify.sh [--platform-tests]" >&2
  exit 2
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"

derived_root="$(mktemp -d "${TMPDIR:-/tmp}/tonetrainer-native-verify.XXXXXX")"
trap 'rm -rf "$derived_root"' EXIT

swift format lint --strict --recursive native/Apps native/Packages/ToneTrainerCore
swift test --package-path native/Packages/ToneTrainerCore --scratch-path "$derived_root/package"

xcodebuild \
  -workspace native/ToneTrainer.xcworkspace \
  -scheme ToneTrainer \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$derived_root/ios" \
  CODE_SIGNING_ALLOWED=NO \
  build

xcodebuild \
  -workspace native/ToneTrainer.xcworkspace \
  -scheme ToneTrainerMac \
  -destination "platform=macOS,arch=$(uname -m)" \
  -derivedDataPath "$derived_root/macos" \
  CODE_SIGNING_ALLOWED=NO \
  build

if [[ "$run_platform_tests" == true ]]; then
  xcrun simctl boot "iPhone 17 Pro" 2>/dev/null || true
  xcrun simctl boot "iPad Pro 13-inch (M5)" 2>/dev/null || true

  xcodebuild \
    -workspace native/ToneTrainer.xcworkspace \
    -scheme ToneTrainer \
    -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.5' \
    -derivedDataPath "$derived_root/iphone-tests" \
    CODE_SIGNING_ALLOWED=NO \
    test

  xcodebuild \
    -workspace native/ToneTrainer.xcworkspace \
    -scheme ToneTrainer \
    -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=26.5' \
    -derivedDataPath "$derived_root/ipad-tests" \
    CODE_SIGNING_ALLOWED=NO \
    test

  xcodebuild \
    -workspace native/ToneTrainer.xcworkspace \
    -scheme ToneTrainerMac \
    -destination "platform=macOS,arch=$(uname -m)" \
    -derivedDataPath "$derived_root/macos-tests" \
    CODE_SIGNING_ALLOWED=NO \
    test
fi

echo "Native verification passed."
