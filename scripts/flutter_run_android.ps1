# Arranca (o repara) el emulador Android y ejecuta: flutter run
# Uso:
#   powershell -ExecutionPolicy Bypass -File scripts\flutter_run_android.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\flutter_run_android.ps1 -Avd Pixel_9a

param(
  [string]$Avd = 'Pixel_9a',
  [string]$ApiBaseUrl = 'http://10.10.0.31:3100',
  [switch]$WipeData
)

$ErrorActionPreference = 'Stop'
$env:Path = "$env:LOCALAPPDATA\Android\sdk\platform-tools;$env:LOCALAPPDATA\Android\sdk\emulator;$env:Path"

function Test-PackageManager([string]$serial) {
  $out = & adb -s $serial shell cmd package list packages -3 2>&1 | Out-String
  return ($LASTEXITCODE -eq 0) -and ($out -notmatch 'Broken pipe|Failure calling service')
}

function Get-EmulatorSerial {
  $text = & adb devices | Out-String
  $m = [regex]::Match($text, 'emulator-\d+\s+device')
  if ($m.Success) { return ($m.Value -split '\s+')[0] }
  return $null
}

$serial = Get-EmulatorSerial
$needsBoot = $true
if ($serial) {
  if (Test-PackageManager $serial) {
    Write-Host "Emulador sano: $serial"
    $needsBoot = $false
  } else {
    Write-Host "Package manager roto en $serial. Reinicio en frio..."
    & adb -s $serial emu kill 2>$null
    Start-Sleep -Seconds 4
  }
}

if ($needsBoot) {
  adb kill-server 2>$null
  Get-Process emulator, qemu-system*, adb -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 3
  adb start-server | Out-Null
  $args = @('-avd', $Avd, '-no-snapshot-load', '-no-snapshot-save', '-no-boot-anim', '-gpu', 'swiftshader_indirect')
  if ($WipeData) { $args = @('-wipe-data') + $args }
  Start-Process -FilePath "$env:LOCALAPPDATA\Android\sdk\emulator\emulator.exe" -ArgumentList $args
  for ($i = 0; $i -lt 100; $i++) {
    Start-Sleep -Seconds 4
    $serial = Get-EmulatorSerial
    if (-not $serial) { Write-Host "Esperando dispositivo... $i"; continue }
    $boot = (& adb -s $serial shell getprop sys.boot_completed 2>$null | Out-String).Trim()
    if ($boot -ne '1') { Write-Host "Esperando boot... $i"; continue }
    $probe = (& adb -s $serial shell cmd package path android 2>&1 | Out-String)
    if ($probe -match 'package:' -and $probe -notmatch 'Broken pipe') {
      Write-Host "Listo: $serial"
      break
    }
    Write-Host "Esperando package manager... $i"
  }
  if (-not $serial -or -not (Test-PackageManager $serial)) {
    throw 'El emulador no recupero el servicio package. Prueba: scripts\flutter_run_android.ps1 -WipeData'
  }
}

Write-Host "Ejecutando flutter run en $serial ..."
flutter run -d $serial `
  --dart-define=APP_ENV=development `
  --dart-define=API_BASE_URL=$ApiBaseUrl
