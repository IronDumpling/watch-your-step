@echo off
setlocal
set "APPDATA=%TEMP%\WatchYourStep-RoadPreview"
if not exist "%APPDATA%" mkdir "%APPDATA%"
start "" "C:\Program Files\Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64.exe" --path "%~dp0.." --script res://tools/road_preview.gd -- --simulation
