#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.47.5}"
FLUTTER_DIR="/tmp/flutter"

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  echo ">>> Installing Flutter SDK ($FLUTTER_VERSION)..."
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"
git config --global --add safe.directory "$FLUTTER_DIR" || true
git config --global --add safe.directory "$(pwd)" || true

flutter --version
flutter config --enable-web --no-analytics
flutter pub get

DART_DEFINES=()
if [ -n "${SUPABASE_URL:-}" ]; then
  DART_DEFINES+=("--dart-define=SUPABASE_URL=${SUPABASE_URL}")
fi
if [ -n "${SUPABASE_ANON_KEY:-}" ]; then
  DART_DEFINES+=("--dart-define=SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}")
fi
if [ -n "${ML_API_URL:-}" ]; then
  DART_DEFINES+=("--dart-define=ML_API_URL=${ML_API_URL}")
fi

flutter build web --release ${DART_DEFINES[@]+"${DART_DEFINES[@]}"}
