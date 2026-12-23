$ErrorActionPreference = 'Stop'
$dashboardRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$backendEnv = Join-Path $dashboardRoot '..\backend\.env'
$dashboardEnv = Join-Path $dashboardRoot '.env.local'
if (-not (Test-Path -LiteralPath $backendEnv)) { throw 'backend/.env is missing.' }
if (Test-Path -LiteralPath $dashboardEnv) { throw 'dashboard/.env.local already exists. Edit it manually to avoid overwriting your settings.' }

$email = (Read-Host 'Dashboard admin email').Trim().ToLowerInvariant()
if ($email -notmatch '^[^@\s]+@[^@\s]+\.[^@\s]+$') { throw 'Enter a valid email address.' }
$securePassword = Read-Host 'Dashboard admin password (hidden)' -AsSecureString
$credential = New-Object System.Management.Automation.PSCredential ('admin', $securePassword)
$plainPassword = $credential.GetNetworkCredential().Password
if ($plainPassword.Length -lt 16) { throw 'Use a password of at least 16 characters.' }

try {
  Push-Location -LiteralPath $dashboardRoot
  $env:DASHBOARD_SETUP_PASSWORD = $plainPassword
  $hash = node -e "import('bcryptjs').then(async b => console.log(await b.hash(process.env.DASHBOARD_SETUP_PASSWORD, 12)))"
} finally {
  Pop-Location
  Remove-Item Env:DASHBOARD_SETUP_PASSWORD -ErrorAction SilentlyContinue
  $plainPassword = $null
}
if ($LASTEXITCODE -ne 0 -or -not $hash) { throw 'Could not hash the password. Run npm install in dashboard first.' }

function New-Secret {
  $bytes = New-Object byte[] 32
  $generator = [Security.Cryptography.RandomNumberGenerator]::Create()
  try { $generator.GetBytes($bytes) } finally { $generator.Dispose() }
  return -join ($bytes | ForEach-Object { $_.ToString('x2') })
}
$apiKey = New-Secret
$sessionSecret = New-Secret
# Next.js expands $ references in .env files. Escape bcrypt's $ separators
# so the value loaded at runtime is the original hash.
$escapedHash = $hash.Replace('$', '\$')
$envText = "SAFRA_API_URL=http://127.0.0.1:8000/api/v1`nADMIN_DASHBOARD_API_KEY=$apiKey`nDASHBOARD_ADMIN_EMAIL=$email`nDASHBOARD_ADMIN_PASSWORD_HASH=$escapedHash`nDASHBOARD_SESSION_SECRET=$sessionSecret`n"
$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($dashboardEnv, $envText, $utf8)

$existing = [System.IO.File]::ReadAllText($backendEnv)
if ($existing -match '(?m)^ADMIN_DASHBOARD_API_KEY=') {
  $existing = [regex]::Replace($existing, '(?m)^ADMIN_DASHBOARD_API_KEY=.*$', "ADMIN_DASHBOARD_API_KEY=$apiKey")
} else {
  $existing = $existing.TrimEnd("`r", "`n") + "`nADMIN_DASHBOARD_API_KEY=$apiKey`n"
}
[System.IO.File]::WriteAllText($backendEnv, $existing, $utf8)
Write-Host 'Local dashboard credentials and matching backend API key are configured. Restart the backend, then run npm run dev in dashboard.'
