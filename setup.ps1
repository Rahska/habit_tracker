# Скрипт первой настройки проекта (Windows PowerShell).
# Запуск из папки проекта:
#   powershell -ExecutionPolicy Bypass -File setup.ps1

$ErrorActionPreference = "Stop"

Write-Host "1/4  flutter create: создаю папку android (lib и test не трогаются)..." -ForegroundColor Cyan
flutter create --platforms android --org kg.ait --project-name habit_tracker .

Write-Host "2/4  flutter pub get: скачиваю пакеты..." -ForegroundColor Cyan
flutter pub get

Write-Host "3/4  build_runner: генерирую код drift / retrofit / json..." -ForegroundColor Cyan
dart run build_runner build --delete-conflicting-outputs

Write-Host "4/4  Настраиваю Android (разрешения и desugaring)..." -ForegroundColor Cyan
$utf8 = New-Object System.Text.UTF8Encoding $false

# Разрешения: интернет и уведомления (Android 13+).
$manifest = "android/app/src/main/AndroidManifest.xml"
$m = [IO.File]::ReadAllText((Resolve-Path $manifest))
if ($m -notmatch "POST_NOTIFICATIONS") {
    $perms = "<uses-permission android:name=`"android.permission.INTERNET`"/>`n    " +
             "<uses-permission android:name=`"android.permission.POST_NOTIFICATIONS`"/>`n    <application"
    $m = ([regex]"<application").Replace($m, $perms, 1)
    [IO.File]::WriteAllText((Resolve-Path $manifest), $m, $utf8)
}

# Core library desugaring — требуется пакету flutter_local_notifications.
$kts = "android/app/build.gradle.kts"
$groovy = "android/app/build.gradle"
if (Test-Path $kts) {
    $g = [IO.File]::ReadAllText((Resolve-Path $kts))
    if ($g -notmatch "isCoreLibraryDesugaringEnabled") {
        $g = $g.Replace("compileOptions {", "compileOptions {`n        isCoreLibraryDesugaringEnabled = true")
        $g += "`ndependencies {`n    coreLibraryDesugaring(`"com.android.tools:desugar_jdk_libs:2.1.4`")`n}`n"
        [IO.File]::WriteAllText((Resolve-Path $kts), $g, $utf8)
    }
} elseif (Test-Path $groovy) {
    $g = [IO.File]::ReadAllText((Resolve-Path $groovy))
    if ($g -notmatch "coreLibraryDesugaringEnabled") {
        $g = $g.Replace("compileOptions {", "compileOptions {`n        coreLibraryDesugaringEnabled true")
        $g += "`ndependencies {`n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'`n}`n"
        [IO.File]::WriteAllText((Resolve-Path $groovy), $g, $utf8)
    }
}

Write-Host ""
Write-Host "Готово! Дальше:" -ForegroundColor Green
Write-Host "  flutter analyze   (должно быть: No issues found)"
Write-Host "  flutter test      (все тесты должны пройти)"
Write-Host "  flutter run       (запуск на эмуляторе или телефоне)"
