@echo off
setlocal
set "GODOT=%USERPROFILE%\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=godot.exe"
start "" "%GODOT%" --disable-vsync --path "%~dp0." -- --mouse-play
