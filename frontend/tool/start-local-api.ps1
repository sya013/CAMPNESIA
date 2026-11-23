$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$backend = Join-Path $projectRoot 'backend'

function Test-LocalApi {
  try { return (Invoke-RestMethod 'http://127.0.0.1:8081/health' -TimeoutSec 2).status -eq 'ok' }
  catch { return $false }
}

if (-not (Test-LocalApi)) {
  $flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
  $flutter = if ($flutterCommand) { $flutterCommand.Source } else { 'C:\flutter\bin\flutter.bat' }
  $dart = Join-Path (Split-Path -Parent $flutter) 'cache\dart-sdk\bin\dart.exe'
  if (-not (Test-Path -LiteralPath $dart)) { throw 'Flutter SDK tidak ditemukan. Tambahkan flutter ke PATH.' }
  $data = Join-Path $backend '.data'
  New-Item -ItemType Directory -Force -Path $data | Out-Null
  if (-not (Test-Path -LiteralPath (Join-Path $backend '.dart_tool/package_config.json'))) {
    Push-Location $backend
    try { & $dart pub get; if ($LASTEXITCODE -ne 0) { throw 'Dependency backend belum siap.' } }
    finally { Pop-Location }
  }
  # These values match the browser configurations in launch.json/run-local.ps1.
  # Only this process and its API child inherit them; Windows settings are unchanged.
  $env:CAMPNESIA_HOST = '127.0.0.1'
  $env:CAMPNESIA_PORT = '8081'
  $env:CAMPNESIA_DATA_DIR = $data
  $env:CAMPNESIA_ALLOWED_ORIGINS = 'http://localhost:8080,http://127.0.0.1:8080'
  $env:CAMPNESIA_SECURE_COOKIES = 'false'
  $apiProcess = Start-Process -FilePath $dart -ArgumentList @('run', 'bin/server.dart') `
    -WorkingDirectory $backend -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput (Join-Path $data 'server.log') `
    -RedirectStandardError (Join-Path $data 'server-error.log')
  $apiProcess.Id | Set-Content -LiteralPath (Join-Path $data 'server.pid')
  for ($attempt = 0; $attempt -lt 150 -and -not (Test-LocalApi); $attempt++) {
    if ($apiProcess.HasExited) { throw 'API gagal dimulai. Periksa backend/.data/server-error.log.' }
    Start-Sleep -Milliseconds 200
  }
  if (-not (Test-LocalApi)) { throw 'API belum siap. Periksa backend/.data/server-error.log.' }
}

# Health alone does not verify browser access: validate credentialed CORS too.
foreach ($origin in @('http://localhost:8080', 'http://127.0.0.1:8080')) {
  try {
    $response = Invoke-WebRequest -UseBasicParsing -Method Options `
      -Uri 'http://127.0.0.1:8081/api/v1/auth/login' -TimeoutSec 3 `
      -Headers @{ Origin = $origin; 'Access-Control-Request-Method' = 'POST'; 'Access-Control-Request-Headers' = 'content-type' }
    if ($response.StatusCode -ne 204 -or
        $response.Headers['Access-Control-Allow-Origin'] -ne $origin -or
        $response.Headers['Access-Control-Allow-Credentials'] -ne 'true') { throw 'CORS tidak sesuai.' }
  } catch {
    throw 'API di port 8081 tidak mengizinkan browser lokal port 8080. Periksa CAMPNESIA_ALLOWED_ORIGINS pada proses API yang berjalan; mulai ulang API sesuai docs/local-auth.md.'
  }
}
Write-Output 'API akun siap di http://127.0.0.1:8081. Database akun: backend/.data/auth.sqlite.'
