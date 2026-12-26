# Run Dart/widget tests that do not invoke native OCR on the Windows host.
[CmdletBinding()]
param([Parameter(ValueFromRemainingArguments)][string[]]$Tests)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
$temporary = Join-Path ((Resolve-Path '.dart_tool').Path) ("widget-packages-{0}.json" -f [guid]::NewGuid())
try {
    $map = Get-Content -Raw '.dart_tool/package_config.json' | ConvertFrom-Json
    $ocr = @($map.packages | Where-Object name -eq 'dartcv4')
    if ($ocr.Count -ne 1) { throw 'Resolve the pinned Flutter dependencies first.' }
    $base = [uri]((Resolve-Path '.dart_tool/package_config.json').Path)
    $root = [uri]::new($base, $ocr[0].rootUri.TrimEnd('/') + '/')
    $ocr[0].rootUri = [uri]::new($root, $ocr[0].packageUri).AbsoluteUri
    $ocr[0].packageUri = ''
    [IO.File]::WriteAllText($temporary, ($map | ConvertTo-Json -Depth 12))
    & flutter "--packages=$temporary" test --no-pub @Tests
    if ($LASTEXITCODE) { throw "Widget tests exited with $LASTEXITCODE." }
} finally {
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
    Pop-Location
}
