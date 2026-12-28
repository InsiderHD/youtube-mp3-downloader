@echo off
REM Startet den YouTube-zu-MP3-Converter per Doppelklick.
powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0YouTube-zu-MP3.ps1"
