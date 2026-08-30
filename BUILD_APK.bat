@echo off
setlocal
cd /d "%~dp0"

echo =============================================
echo GeM ComplianceAI - Android Release Build
echo =============================================

where flutter >nul 2>nul
if errorlevel 1 (
  echo ERROR: Flutter was not found in PATH.
  echo Install Flutter and reopen this terminal.
  pause
  exit /b 1
)

if not exist "android\app\src\main\AndroidManifest.xml" (
  echo Generating Android platform files...
  flutter create --platforms=android .
  if errorlevel 1 goto :failed
)

echo Adding document camera/media permissions...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p='android/app/src/main/AndroidManifest.xml'; $s=Get-Content $p -Raw; if($s -notmatch 'android.permission.CAMERA'){ $s=$s -replace '(<manifest[^>]*>)', '$1`r`n    <uses-permission android:name=\"android.permission.CAMERA\"/>`r`n    <uses-permission android:name=\"android.permission.READ_MEDIA_IMAGES\"/>`r`n    <uses-permission android:name=\"android.permission.READ_EXTERNAL_STORAGE\"/>`r`n    <uses-feature android:name=\"android.hardware.camera\" android:required=\"false\"/>'; Set-Content -Path $p -Value $s }"
if errorlevel 1 goto :failed

echo Installing Flutter packages...
flutter pub get
if errorlevel 1 goto :failed

echo Building release APK...
flutter clean
flutter build apk --release
if errorlevel 1 goto :failed

echo.
echo =============================================
echo BUILD SUCCESSFUL
echo APK: build\app\outputs\flutter-apk\app-release.apk
echo =============================================
pause
exit /b 0

:failed
echo.
echo BUILD FAILED. Read the error above.
pause
exit /b 1
