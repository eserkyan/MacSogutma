@echo off
rem Cift tiklayarak calistirin: veritabani yedegini backups\ klasorune alir.
rem Sonra MacSogutma klasorunu oldugu gibi diger bilgisayara kopyalayin.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\tasimaya-hazirla.ps1"
echo.
pause
