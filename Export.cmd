@echo off
rem Export the Windows release build and zip it into the folder above the project.
setlocal
cd /d "%~dp0"
set "GODOT=C:\Program Files\Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64_console.exe"
set "OUT=build\WatchYourStep"
for /f %%i in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd-HHmm"') do set "STAMP=%%i"
for %%i in ("%~dp0..") do set "ZIP=%%~fi\WatchYourStep-%STAMP%.zip"

if not exist "%GODOT%" echo Godot not found: %GODOT%& goto fail
if exist "%OUT%" rmdir /s /q "%OUT%"
mkdir "%OUT%" || goto fail

"%GODOT%" --headless --path . --import || goto fail
"%GODOT%" --headless --path . --export-release "Windows" "%OUT%\WatchYourStep.exe" || goto fail
if not exist "%OUT%\WatchYourStep.exe" goto fail

powershell -NoProfile -Command "$ErrorActionPreference='Stop'; Compress-Archive -Path $env:OUT -DestinationPath $env:ZIP -Force" || goto fail
echo.
echo Done: %ZIP%
if not "%~1"=="--no-pause" pause
exit /b 0

:fail
echo.
echo Export FAILED. See the messages above.
if not "%~1"=="--no-pause" pause
exit /b 1
