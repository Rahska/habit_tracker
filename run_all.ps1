# Полная сборка и запуск проекта: генерация кода, анализ, тесты, эмулятор, запуск.
# Весь вывод пишется в run_log.txt рядом с этим файлом.

$ErrorActionPreference = "Continue"
Set-Location $PSScriptRoot
$log = Join-Path $PSScriptRoot "run_log.txt"
Set-Content -Path $log -Value "=== run_all $(Get-Date) ===" -Encoding UTF8

function Log([string]$text) {
    Write-Host $text -ForegroundColor Cyan
    Add-Content -Path $log -Value $text -Encoding UTF8
}

function Run([string]$title, [string]$command) {
    Log ""
    Log ">>> $title : $command"
    cmd /c "$command 2>&1" | ForEach-Object {
        Write-Host $_
        Add-Content -Path $log -Value $_ -Encoding UTF8
    }
    Log "<<< exit code: $LASTEXITCODE"
    return $LASTEXITCODE
}

# Flutter, который уже установлен на этом компьютере.
$flutterBin = Join-Path $env:LOCALAPPDATA "flutter_sdk\flutter\bin"
if (Test-Path (Join-Path $flutterBin "flutter.bat")) {
    $env:Path = "$flutterBin;$env:Path"
}

Run "Версия Flutter" "flutter --version" | Out-Null
Run "Проверка окружения" "flutter doctor -v" | Out-Null

if (-not (Test-Path "android")) {
    Run "Создание Android-части" "flutter create --platforms android --org kg.ait --project-name habit_tracker ." | Out-Null
}
$code = Run "Загрузка пакетов" "flutter pub get"
if ($code -ne 0) { Log "!!! pub get не прошёл"; Read-Host "Нажми Enter"; exit 1 }

Run "Генерация кода" "dart run build_runner build --delete-conflicting-outputs" | Out-Null

# Настройка Android: разрешения и desugaring.
$utf8 = New-Object System.Text.UTF8Encoding $false
$manifest = Join-Path $PSScriptRoot "android\app\src\main\AndroidManifest.xml"
if (Test-Path $manifest) {
    $m = [IO.File]::ReadAllText($manifest)
    if ($m -notmatch "POST_NOTIFICATIONS") {
        $perms = "<uses-permission android:name=`"android.permission.INTERNET`"/>`n    " +
                 "<uses-permission android:name=`"android.permission.POST_NOTIFICATIONS`"/>`n    <application"
        $m = ([regex]"<application").Replace($m, $perms, 1)
        [IO.File]::WriteAllText($manifest, $m, $utf8)
        Log "Manifest: разрешения добавлены"
    }
}
$kts = Join-Path $PSScriptRoot "android\app\build.gradle.kts"
$groovy = Join-Path $PSScriptRoot "android\app\build.gradle"
if (Test-Path $kts) {
    $g = [IO.File]::ReadAllText($kts)
    if ($g -notmatch "isCoreLibraryDesugaringEnabled") {
        $g = $g.Replace("compileOptions {", "compileOptions {`n        isCoreLibraryDesugaringEnabled = true")
        $g += "`ndependencies {`n    coreLibraryDesugaring(`"com.android.tools:desugar_jdk_libs:2.1.4`")`n}`n"
        [IO.File]::WriteAllText($kts, $g, $utf8)
        Log "build.gradle.kts: desugaring включён"
    }
} elseif (Test-Path $groovy) {
    $g = [IO.File]::ReadAllText($groovy)
    if ($g -notmatch "coreLibraryDesugaringEnabled") {
        $g = $g.Replace("compileOptions {", "compileOptions {`n        coreLibraryDesugaringEnabled true")
        $g += "`ndependencies {`n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'`n}`n"
        [IO.File]::WriteAllText($groovy, $g, $utf8)
        Log "build.gradle: desugaring включён"
    }
}

Run "Статический анализ" "flutter analyze" | Out-Null
Run "Тесты" "flutter test" | Out-Null

# Эмулятор: если ни одно Android-устройство не подключено, запускаем первый эмулятор.
function Get-AndroidDevice {
    $json = cmd /c "flutter devices --machine 2>nul"
    try {
        $devices = ($json -join "`n") | ConvertFrom-Json
        return ($devices | Where-Object { $_.targetPlatform -like "android*" } | Select-Object -First 1)
    } catch { return $null }
}

$device = Get-AndroidDevice
if (-not $device) {
    $emus = cmd /c "flutter emulators 2>&1"
    $emus | ForEach-Object { Add-Content -Path $log -Value $_ -Encoding UTF8 }
    $emuId = $null
    foreach ($line in $emus) {
        if ($line -match "^\s*(\S+)\s+•" -and $line -notmatch "^\s*Id\s") { $emuId = $Matches[1]; break }
    }
    if ($emuId) {
        Log "Запускаю эмулятор: $emuId"
        Start-Process -FilePath "cmd" -ArgumentList "/c flutter emulators --launch $emuId" -WindowStyle Hidden
        for ($i = 0; $i -lt 120 -and -not $device; $i++) {
            Start-Sleep -Seconds 5
            $device = Get-AndroidDevice
        }
    } else {
        Log "!!! Эмулятор не найден"
    }
}

if ($device) {
    Log "Устройство: $($device.name) ($($device.id))"
    Log "Запуск приложения (первая сборка может занять 3-10 минут)..."
    Run "Запуск" "flutter run -d $($device.id)" | Out-Null
} else {
    Log "!!! Нет Android-устройства для запуска"
}

Log "=== конец ==="
Read-Host "Нажми Enter, чтобы закрыть окно"
