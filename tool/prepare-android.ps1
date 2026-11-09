param([string]$DeviceId, [switch]$Run)

$ErrorActionPreference = 'Stop'
$adbCommand = Get-Command adb -ErrorAction SilentlyContinue
$adb = if ($adbCommand) { $adbCommand.Source } else { $null }
if (-not $adb) {
  foreach ($sdkRoot in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA 'Android\Sdk'))) {
    if ($sdkRoot) {
      $candidate = Join-Path $sdkRoot 'platform-tools\adb.exe'
      if (Test-Path -LiteralPath $candidate) { $adb = $candidate; break }
    }
  }
}
if (-not $adb) { throw 'ADB tidak ditemukan. Atur ANDROID_HOME ke folder Android SDK atau tambahkan platform-tools ke PATH.' }

$deviceLines = & $adb devices
if ($LASTEXITCODE -ne 0) { throw 'ADB tidak dapat membaca perangkat.' }
$readyDevices = @($deviceLines | ForEach-Object {
  if ($_ -match '^(\S+)\s+device\s*$') { $Matches[1] }
})
if ($DeviceId) {
  if ($readyDevices -notcontains $DeviceId) { throw 'Perangkat belum siap. Sambungkan USB dan izinkan USB debugging pada HP.' }
} elseif ($readyDevices.Count -eq 1) {
  $DeviceId = $readyDevices[0]
} elseif ($readyDevices.Count -eq 0) {
  throw 'Tidak ada perangkat siap. Sambungkan HP, aktifkan USB debugging, dan terima izin koneksi laptop.'
} else {
  # Android Studio can connect to the same phone over USB and wireless ADB.
  # Group by hardware serial before treating the transports as different phones.
  $transports = @($readyDevices | ForEach-Object {
    $transportId = $_
    $hardwareId = ((& $adb -s $transportId shell getprop ro.serialno) -join '').Trim()
    if ($LASTEXITCODE -ne 0 -or -not $hardwareId) { $hardwareId = $transportId }
    [pscustomobject]@{ Id = $transportId; HardwareId = $hardwareId }
  })
  if (@($transports.HardwareId | Select-Object -Unique).Count -ne 1) {
    throw 'Ada beberapa perangkat berbeda. Jalankan tool/prepare-android.ps1 -DeviceId SERIAL sesuai adb devices.'
  }
  $usbTransport = @($transports | Where-Object { $_.Id -eq $_.HardwareId })
  $DeviceId = if ($usbTransport.Count -eq 1) { $usbTransport[0].Id } else { $transports[0].Id }
}

& (Join-Path $PSScriptRoot 'start-local-api.ps1')
& $adb -s $DeviceId reverse tcp:8081 tcp:8081
if ($LASTEXITCODE -ne 0) { throw 'Penerusan port API gagal. Periksa koneksi ADB lalu coba lagi.' }
Write-Output "API untuk perangkat $DeviceId siap melalui ADB pada http://127.0.0.1:8081."

if ($Run) {
  $flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
  $flutter = if ($flutterCommand) { $flutterCommand.Source } else { 'C:\flutter\bin\flutter.bat' }
  if (-not (Test-Path -LiteralPath $flutter)) { throw 'Flutter SDK tidak ditemukan. Tambahkan flutter ke PATH.' }
  Push-Location (Split-Path -Parent $PSScriptRoot)
  try {
    & $flutter run -d $DeviceId --no-pub --dart-define=CAMPNESIA_DEMO=false --dart-define=CAMPNESIA_API_BASE_URL=http://127.0.0.1:8081/api/v1/
    if ($LASTEXITCODE -ne 0) { throw 'Flutter Run gagal. Periksa pesan pada terminal.' }
  } finally { Pop-Location }
} else {
  Write-Output 'Android Studio: pilih CAMPNESIA Android lokal lalu Run. Ulangi persiapan setelah koneksi ADB terputus.'
  Write-Output 'Atau gunakan -Run untuk menyiapkan koneksi dan menjalankan aplikasi dalam satu perintah.'
}
