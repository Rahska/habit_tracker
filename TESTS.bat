@echo off
chcp 65001 >nul
rem Проверка проекта одним кликом: пакеты, генерация кода, анализ, тесты,
rem сборка APK и автоповорот на эмуляторе. Весь вывод - в test_log.txt.
cd /d "%~dp0"
set "PATH=%LOCALAPPDATA%\flutter_sdk\flutter\bin;%PATH%"
set "ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
set "LOG=test_log.txt"
echo === CHECK %date% %time% === > "%LOG%"

echo [1/6] Пакеты (flutter pub get)...
call flutter pub get >> "%LOG%" 2>&1
echo pub get exit code: %errorlevel% >> "%LOG%"

echo [2/6] Генерация кода (build_runner)...
call dart run build_runner build --delete-conflicting-outputs >> "%LOG%" 2>&1
echo build_runner exit code: %errorlevel% >> "%LOG%"

echo [3/6] Проверка кода (flutter analyze)...
call flutter analyze >> "%LOG%" 2>&1
echo analyze exit code: %errorlevel% >> "%LOG%"

echo [4/6] Тесты (flutter test)...
call flutter test >> "%LOG%" 2>&1
echo test exit code: %errorlevel% >> "%LOG%"

echo [5/6] Сборка APK для телефона (3-5 минут)...
call flutter build apk --release >> "%LOG%" 2>&1
echo build apk exit code: %errorlevel% >> "%LOG%"
if exist "build\app\outputs\flutter-apk\app-release.apk" copy /y "build\app\outputs\flutter-apk\app-release.apk" "HabitTracker.apk" >nul

echo [6/6] Автоповорот на эмуляторе...
if exist "%ADB%" "%ADB%" shell settings put system accelerometer_rotation 1 >> "%LOG%" 2>&1
echo autorotate exit code: %errorlevel% >> "%LOG%"

echo.
echo Готово! Результат в test_log.txt
findstr /C:"No issues" /C:"issues found" /C:"All tests passed" /C:"Some tests failed" /C:"exit code" /C:"Built " "%LOG%"
pause
