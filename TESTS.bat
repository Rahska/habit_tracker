@echo off
chcp 65001 >nul
rem Только проверка: flutter analyze + flutter test. Результат в test_log.txt.
cd /d "%~dp0"
set "PATH=%LOCALAPPDATA%\flutter_sdk\flutter\bin;%PATH%"
echo === TESTS %date% %time% === > test_log.txt
echo.
echo Проверка кода (flutter analyze)...
call flutter analyze >> test_log.txt 2>&1
echo analyze exit code: %errorlevel% >> test_log.txt
echo Тесты (flutter test)...
call flutter test >> test_log.txt 2>&1
echo test exit code: %errorlevel% >> test_log.txt
echo.
echo Готово! Результат в test_log.txt
type test_log.txt | findstr /C:"No issues" /C:"issues found" /C:"All tests passed" /C:"Some tests failed" /C:"exit code"
pause
