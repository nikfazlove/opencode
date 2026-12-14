#!/usr/bin/env bash
set -euo pipefail

# Собирает неподписанный .ipa для установки через AltStore / SideStore.
# Запуск: ./scripts/build_ipa.sh

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

BUILD_DIR="$ROOT/build"
DERIVED="$BUILD_DIR/DerivedData"
OUT="$BUILD_DIR/Planner.ipa"

echo "==> Building Planner (Release, iphoneos, unsigned)..."
xcodebuild \
  -project Planner.xcodeproj \
  -scheme Planner \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP="$DERIVED/Build/Products/Release-iphoneos/Planner.app"
if [ ! -d "$APP" ]; then
  echo "ERROR: app not found at $APP" >&2
  exit 1
fi

echo "==> Packaging .ipa..."
rm -rf "$BUILD_DIR/ipa" "$OUT"
mkdir -p "$BUILD_DIR/ipa/Payload"
cp -R "$APP" "$BUILD_DIR/ipa/Payload/"
(cd "$BUILD_DIR/ipa" && zip -qry "$OUT" Payload)

echo "==> Done: $OUT"
ls -lh "$OUT"
