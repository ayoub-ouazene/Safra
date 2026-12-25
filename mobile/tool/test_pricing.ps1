# Tests the actual production calculator without running the unrelated OCR native build hook.
$ErrorActionPreference = 'Stop'
$safraMobileRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$safraHarness = Join-Path ([IO.Path]::GetTempPath()) ('safra-pricing-tests-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $safraHarness 'test') -Force | Out-Null
$safraUtf8 = New-Object System.Text.UTF8Encoding($false)
$safraPubspec = @'
name: safra_pricing_ui_check
publish_to: none
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  intl: ^0.20.2
dev_dependencies:
  flutter_test:
    sdk: flutter
'@
[IO.File]::WriteAllText((Join-Path $safraHarness 'pubspec.yaml'), $safraPubspec, $safraUtf8)
$safraSourceUri = ([Uri]((Join-Path $safraMobileRoot 'lib') + [IO.Path]::DirectorySeparatorChar)).AbsoluteUri
$safraTestText = [IO.File]::ReadAllText((Join-Path $safraMobileRoot 'test/features/agency/pricing_workbench_test.dart'))
[IO.File]::WriteAllText((Join-Path $safraHarness 'test/pricing_workbench_test.dart'), $safraTestText.Replace('package:mobile/', $safraSourceUri), $safraUtf8)
Write-Output "Testing production calculator widgets in $safraHarness"
Push-Location $safraHarness
try {
    flutter pub get --offline
    if ($LASTEXITCODE -ne 0) { throw 'Dependency resolution failed. Run flutter pub get in mobile first.' }
    flutter test --no-pub --reporter expanded
    if ($LASTEXITCODE -ne 0) { throw 'Pricing tests failed.' }
} finally { Pop-Location }
