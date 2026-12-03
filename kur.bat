@echo off
rem Cift tiklayarak calistirin: projeyi kurar/acar, bos veritabanina son yedegi yukler.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\kur.ps1"
echo.
pause
