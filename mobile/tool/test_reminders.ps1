# Runs the production reminder widgets without invoking the unrelated OCR native build hook.
$ErrorActionPreference = 'Stop'
$safraMobileRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$safraHarness = Join-Path ([IO.Path]::GetTempPath()) ('safra-reminder-tests-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $safraHarness 'test') -Force | Out-Null
$safraUtf8 = New-Object System.Text.UTF8Encoding($false)
$safraPubspec = @'
name: safra_reminder_ui_check
publish_to: none
environment:
  sdk: '>=3.13.0 <4.0.0'
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  intl: ^0.20.2
  shared_preferences: ^2.5.3
dev_dependencies:
  flutter_test:
    sdk: flutter
'@
[IO.File]::WriteAllText((Join-Path $safraHarness 'pubspec.yaml'), $safraPubspec, $safraUtf8)
$safraSourceUri = ([Uri]((Join-Path $safraMobileRoot 'lib') + [IO.Path]::DirectorySeparatorChar)).AbsoluteUri
foreach ($safraTestName in @('reminder_sheet_test.dart', 'guest_reminder_history_test.dart', 'reminder_notifications_test.dart')) {
    $safraTestText = [IO.File]::ReadAllText((Join-Path $safraMobileRoot "test/features/reminders/$safraTestName"))
    [IO.File]::WriteAllText((Join-Path $safraHarness "test/$safraTestName"), $safraTestText.Replace('package:mobile/', $safraSourceUri), $safraUtf8)
}
Write-Output "Testing production reminder widgets in $safraHarness"
Push-Location $safraHarness
try {
    flutter pub get --offline
    if ($LASTEXITCODE -ne 0) { throw 'Dependency resolution failed. Run flutter pub get in mobile first.' }
    flutter test --no-pub --reporter expanded
    if ($LASTEXITCODE -ne 0) { throw 'Reminder tests failed.' }
} finally { Pop-Location }
