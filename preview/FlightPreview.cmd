@echo off
setlocal
set "APPDATA=%TEMP%\WatchYourStep-FlightPreview"
if not exist "%APPDATA%" mkdir "%APPDATA%"
start "" "C:\Program Files\Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64.exe" --path "%~dp0.." --script res://tools/flight_preview.gd -- --simulation
