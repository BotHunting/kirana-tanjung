<<<<<<< Updated upstream
$ErrorActionPreference = "Stop"
$Version = "1.2.3"
$OutputDir = "build\app\outputs\flutter-apk"

Write-Host "=== 1. BERSIHKAN CACHE & AMBIL DEPENDENSI ===" -ForegroundColor Cyan
flutter clean
flutter pub get

Write-Host "=== 2. KOMPILASI SPLIT ABI (KENTANG & MEDIUM) ===" -ForegroundColor Cyan
flutter build apk --release --obfuscate --split-debug-info=build\app\outputs\symbols --split-per-abi

Write-Host "=== MENGGANTI NAMA BERKAS SPLIT APK ===" -ForegroundColor Yellow
Move-Item -Path "$OutputDir\app-armeabi-v7a-release.apk" -Destination "$OutputDir\Natala-Studio-Kentang-v$Version.apk" -Force
Move-Item -Path "$OutputDir\app-arm64-v8a-release.apk" -Destination "$OutputDir\Natala-Studio-Medium-v$Version.apk" -Force

Write-Host "=== 3. KOMPILASI UNIVERSAL FAT APK (SUPER) ===" -ForegroundColor Cyan
flutter build apk --release --obfuscate --split-debug-info=build\app\outputs\symbols

Write-Host "=== MENGGANTI NAMA BERKAS UNIVERSAL APK ===" -ForegroundColor Yellow
Move-Item -Path "$OutputDir\app-release.apk" -Destination "$OutputDir\Natala-Studio-Super-Universal-v$Version.apk" -Force

Write-Host "=== PROSES BUILD SELESAI DENGAN SUKSES ===" -ForegroundColor Green
Get-ChildItem -Path "$OutputDir\Natala-Studio-*.apk" | Select-Object Name, Length
=======
﻿$env:JAVA_HOME="C:\Android\jdk-17"
$env:ANDROID_HOME="C:\Users\Dishub\AppData\Local\Android\Sdk"
$env:ANDROID_SDK_ROOT=$env:ANDROID_HOME
$env:PATH="$env:JAVA_HOME\bin;$env:ANDROID_HOME\platform-tools;$env:PATH"
Set-Location "C:/GitHub/kirana-tanjung/flutter"
$VERSION="1.1.3"
$OUTPUT_DIR="build/app/outputs/flutter-apk"
"=== 1. CLEAN & PUB GET ==="
flutter clean
flutter pub get
"=== 2. SPLIT ABI ==="
flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols --split-per-abi
"=== RENAME SPLIT ==="
if (Test-Path "$OUTPUT_DIR/app-armeabi-v7a-release.apk") { Move-Item "$OUTPUT_DIR/app-armeabi-v7a-release.apk" "$OUTPUT_DIR/Natala-Studio-Kentang-v$VERSION.apk" -Force }
if (Test-Path "$OUTPUT_DIR/app-arm64-v8a-release.apk") { Move-Item "$OUTPUT_DIR/app-arm64-v8a-release.apk" "$OUTPUT_DIR/Natala-Studio-Medium-v$VERSION.apk" -Force }
"=== 3. UNIVERSAL ==="
flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
if (Test-Path "$OUTPUT_DIR/app-release.apk") { Move-Item "$OUTPUT_DIR/app-release.apk" "$OUTPUT_DIR/Natala-Studio-Super-Universal-v$VERSION.apk" -Force }
"=== DONE ==="
Get-ChildItem "$OUTPUT_DIR/Natala-Studio-*.apk" -ErrorAction SilentlyContinue | Select-Object Name,Length | Format-Table -AutoSize
>>>>>>> Stashed changes
