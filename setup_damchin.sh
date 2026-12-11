#!/usr/bin/env bash
set -e
echo "============================================"
echo "  Damchin Offline Flutter App - Setup Script"
echo "============================================"
if [ ! -d "android" ]; then
  echo "[1/4] Generating platform folders (Android/iOS)..."
  flutter create . --org com.damchin --project-name damchin
fi
echo "[2/4] Installing Flutter dependencies..."
flutter pub get
echo "[3/4] Generating FA/EN localization files..."
flutter gen-l10n
echo "[4/4] Generating Drift SQLite database code..."
dart run build_runner build --delete-conflicting-outputs
echo "Done! Apply platform_configs files to android/ and ios/, then run: flutter run"
