#!/usr/bin/env bash
set -euo pipefail

FLUTTER_SDK_DIR="${FLUTTER_SDK_DIR:-/tmp/veralume-flutter}"
if [[ ! -x "$FLUTTER_SDK_DIR/bin/flutter" ]]; then
  git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_SDK_DIR"
fi
export PATH="$FLUTTER_SDK_DIR/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true

flutter config --enable-web
flutter pub get
dart pub global activate webdev
dart run sqflite_common_ffi_web:setup
flutter build web --release --web-content-hash --no-web-resources-cdn
BUILD_VERSION="$(git rev-parse --short HEAD 2>/dev/null || date +%s)"
sed -i "s/__BUILD_VERSION__/${BUILD_VERSION}/g" build/web/sw.js
