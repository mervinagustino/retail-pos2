#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

FLUTTER_BIN="${FLUTTER_BIN:-flutter}"
if ! command -v "$FLUTTER_BIN" >/dev/null 2>&1 && [[ -x /opt/flutter/bin/flutter ]]; then
  FLUTTER_BIN=/opt/flutter/bin/flutter
fi
if ! command -v "$FLUTTER_BIN" >/dev/null 2>&1; then
  echo "Flutter SDK not found. Add Flutter to PATH or set FLUTTER_BIN." >&2
  exit 127
fi

# Firebase is opt-in. Keep local/offline builds reproducible without Firebase
# configuration files; set FIREBASE_ENABLED=true only when all flavor configs
# are present.
if [[ "${FIREBASE_ENABLED:-false}" == "true" ]]; then
  for flavor in owner admin customer; do
    config="android/app/src/${flavor}/google-services.json"
    if [[ ! -s "$config" ]]; then
      echo "Firebase is enabled but $config is missing or empty." >&2
      exit 2
    fi
  done
  export ORG_GRADLE_PROJECT_firebaseEnabled=true
  FIREBASE_ENABLED_BUILD=true
else
  unset ORG_GRADLE_PROJECT_firebaseEnabled || true
  FIREBASE_ENABLED_BUILD=false
fi

"$FLUTTER_BIN" pub get
"$FLUTTER_BIN" analyze --no-fatal-infos
"$FLUTTER_BIN" test --reporter expanded

APP_VERSION="$(sed -n 's/^version:[[:space:]]*//p' pubspec.yaml | head -n 1)"
if [[ -z "$APP_VERSION" ]]; then
  echo "Could not read version from pubspec.yaml." >&2
  exit 1
fi

BUILD_NAME="${APP_VERSION%%+*}"
BUILD_NUMBER="${APP_VERSION##*+}"
if [[ "$BUILD_NUMBER" == "$APP_VERSION" ]]; then
  BUILD_NUMBER=1
fi

mkdir -p release-apks
for flavor in owner admin customer; do
  echo "Building ${flavor} release APK (Firebase=${FIREBASE_ENABLED_BUILD})..."
  "$FLUTTER_BIN" build apk --release \
    --flavor "$flavor" \
    --dart-define="APP_FLAVOR=$flavor" \
    --dart-define="FIREBASE_ENABLED=$FIREBASE_ENABLED_BUILD" \
    --build-name="$BUILD_NAME" \
    --build-number="$BUILD_NUMBER"

  # Flutter places flavored APKs under build/app/outputs/flutter-apk.
  # Keep the Gradle output path as a fallback for toolchain variations.
  apk_path=""
  for candidate in \
    "build/app/outputs/flutter-apk/app-${flavor}-release.apk" \
    "android/app/build/outputs/apk/${flavor}/release/app-${flavor}-release.apk"; do
    if [[ -s "$candidate" ]]; then
      apk_path="$candidate"
      break
    fi
  done

  if [[ -z "$apk_path" ]]; then
    echo "Build reported success but app-${flavor}-release.apk was not found." >&2
    find build android/app/build/outputs -type f -name "*.apk" -print 2>/dev/null || true
    exit 1
  fi

  case "$flavor" in
    owner) destination="retail-pos-owner-${APP_VERSION}.apk" ;;
    admin) destination="retail-pos-admin-${APP_VERSION}.apk" ;;
    customer) destination="retail-pos-customer-display-${APP_VERSION}.apk" ;;
  esac
  cp -f "$apk_path" "release-apks/$destination"
done

echo "Release APKs created:"
ls -lh release-apks/*.apk
