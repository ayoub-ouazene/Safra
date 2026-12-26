[CmdletBinding()]
param(
    [string]$OutputDirectory = 'build/shorebird-android/android-build-5'
)

$ErrorActionPreference = 'Stop'
$mobileRoot = Split-Path -Parent $PSScriptRoot
$releaseCertificate = 'd46702d2401cd3f4cc67ba8150783d0eeb314c3ff9b674e00786dea0f51410c0'
$targets = @(
    @{ Abi = 'armeabi-v7a'; Platform = 'android-arm'; BuildNumber = 4005 }
    @{ Abi = 'arm64-v8a'; Platform = 'android-arm64'; BuildNumber = 4006 }
    @{ Abi = 'x86_64'; Platform = 'android-x64'; BuildNumber = 4007 }
)

Push-Location -LiteralPath $mobileRoot
try {
    if (-not (Test-Path -LiteralPath 'shorebird.yaml' -PathType Leaf)) {
        throw 'Run shorebird login and shorebird init --display-name Safra from mobile first.'
    }

    $shorebird = Get-Command shorebird -ErrorAction Stop
    $sdk = $env:ANDROID_HOME
    if (-not $sdk) { $sdk = $env:ANDROID_SDK_ROOT }
    if (-not $sdk) { $sdk = Join-Path $env:LOCALAPPDATA 'Android/sdk' }
    $buildTools = Get-ChildItem -LiteralPath (Join-Path $sdk 'build-tools') -Directory |
        Where-Object {
            (Test-Path (Join-Path $_.FullName 'aapt.exe')) -and
            (Test-Path (Join-Path $_.FullName 'apksigner.bat'))
        } | Sort-Object Name -Descending | Select-Object -First 1
    if (-not $buildTools) {
        throw 'Install Android SDK Build Tools (aapt and apksigner) or set ANDROID_HOME to the SDK.'
    }

    $aapt = Join-Path $buildTools.FullName 'aapt.exe'
    $apksigner = Join-Path $buildTools.FullName 'apksigner.bat'
    $outputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
    if (Test-Path -LiteralPath $outputPath) {
        throw "Output directory already exists: $outputPath. Use -OutputDirectory with a fresh path."
    }
    New-Item -ItemType Directory -Path $outputPath | Out-Null
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    # Shorebird exports the AAB and its manifest. Preserve the APK separately
    # before the next ABI build reuses the Flutter APK output path.
    $apk = Join-Path $mobileRoot 'build/app/outputs/flutter-apk/app-release.apk'
    foreach ($target in $targets) {
        $abi = $target.Abi
        $buildNumber = $target.BuildNumber
        $exportPath = Join-Path $outputPath $abi
        & $shorebird release android --no-upload --artifact apk --flutter-version 3.50.4 `
            --target-platform $target.Platform --build-name 0.1.0 --build-number $buildNumber `
            --export-dir $exportPath
        if ($LASTEXITCODE -ne 0) { throw "Shorebird build failed for $abi." }
        if (-not (Test-Path -LiteralPath (Join-Path $exportPath 'release-android.json') -PathType Leaf)) {
            throw "Shorebird did not export an Android release manifest for $abi."
        }

        $badging = & $aapt dump badging $apk
        if ($LASTEXITCODE -ne 0 -or
            ($badging -join "`n") -notmatch "(?m)^package: name='com\.safra\.app' versionCode='$buildNumber' versionName='0\.1\.0'") {
            throw "Unexpected application ID or version in $abi APK."
        }
        if ("native-code: '$abi'" -notin $badging -or "sdkVersion:'24'" -notin $badging) {
            throw "Expected only $abi and minSdk 24 in the APK."
        }

        $signature = & $apksigner verify --print-certs $apk
        if ($LASTEXITCODE -ne 0 -or
            "Signer #1 certificate SHA-256 digest: $releaseCertificate" -notin $signature) {
            throw "APK for $abi does not verify with the official Safra certificate."
        }

        $archive = [IO.Compression.ZipFile]::OpenRead($apk)
        try {
            $requiredEntries = @('assets/flutter_assets/shorebird.yaml')
            $requiredEntries += @('libapp.so', 'libflutter.so', 'libdartcv.so', 'libmlkit_google_ocr_pipeline.so',
                'libonnxruntime.so', 'libonnxruntime4j_jni.so', 'libsqlite3.so') | ForEach-Object { "lib/$abi/$_" }
            foreach ($entry in $requiredEntries) {
                if (-not $archive.GetEntry($entry)) { throw "Missing $entry in $abi APK." }
            }
        }
        finally {
            $archive.Dispose()
        }

        $distributionApk = Join-Path $outputPath "app-$abi-release.apk"
        Copy-Item -LiteralPath $apk -Destination $distributionApk
        Get-Item -LiteralPath $distributionApk | Select-Object Name, Length
        Get-FileHash -LiteralPath $distributionApk -Algorithm SHA256
    }
}
finally {
    Pop-Location
}
