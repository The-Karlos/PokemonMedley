@echo off
powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File "%~dp0pokemon_sprite_editor.ps1" %*
if errorlevel 1 pause
