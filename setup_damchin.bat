@echo off
echo ============================================
echo   Damchin Offline Flutter App - Setup Script
echo ============================================
echo [1/4] Generating platform folders (Android/iOS)...
if not exist android (
  flutter create . --org com.damchin --project-name damchin
)
echo [2/4] Installing Flutter dependencies...
call flutter pub get
echo [3/4] Generating FA/EN localization files...
call flutter gen-l10n
echo [4/4] Generating Drift SQLite database code...
call dart run build_runner build --delete-conflicting-outputs
echo.
echo Setup complete! Apply platform_configs files to android/ and ios/, then run: flutter run
pause
