$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
$flutter = if ($flutterCommand) { $flutterCommand.Source } else { 'C:\flutter\bin\flutter.bat' }
$dart = Join-Path (Split-Path -Parent $flutter) 'cache\dart-sdk\bin\dart.exe'
if (-not (Test-Path -LiteralPath $dart)) { throw 'Flutter SDK tidak ditemukan. Tambahkan flutter ke PATH.' }
& (Join-Path $PSScriptRoot 'start-local-api.ps1')
Push-Location $projectRoot
try {
  & $flutter run -d chrome --web-hostname=localhost --web-port=8080 --no-pub --dart-define=CAMPNESIA_DEMO=false
} finally { Pop-Location }
