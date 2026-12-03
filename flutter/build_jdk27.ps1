$ErrorActionPreference = "Continue"
Set-Location C:\GitHub\kirana-tanjung\flutter
$env:JAVA_HOME = "C:\Android\jdk-27.0.1.1"
$env:ANDROID_HOME = "C:\Android\Sdk"
$env:ANDROID_SDK_ROOT = "C:\Android\Sdk"
$env:PATH = "$env:JAVA_HOME\bin;$env:ANDROID_HOME\platform-tools;$env:PATH"
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build\app\outputs\symbols *>&1 | Tee-Object -FilePath build_jdk27.log
"EXITCODE=$LASTEXITCODE" | Out-File -Append build_jdk27.log
