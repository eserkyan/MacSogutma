# Projeyi baska bilgisayara tasimadan once calistirin.
# Veritabaninin yedegini backups\ klasorune alir; sonra MacSogutma klasorunu
# oldugu gibi kopyalamaniz yeterlidir.
# Docker ilerleme mesajlarini stderr'e yazar; hatalar $LASTEXITCODE ile kontrol edilir.
$ErrorActionPreference = "Continue"
Set-Location (Split-Path $PSScriptRoot -Parent)
. "$PSScriptRoot\_ortak.ps1"

Initialize-Docker
Assert-NoOtherInstall

Write-Step "Veritabani servisi aciliyor..."
docker compose up -d db
if ($LASTEXITCODE -ne 0) { Stop-WithError "Veritabani servisi baslatilamadi." }
Wait-ServiceHealthy "db"

Write-Step "Veritabani yedekleniyor..."
New-Item -ItemType Directory -Force backups | Out-Null
$file = "backups\hvac_$(Get-Date -Format 'yyyyMMdd_HHmmss').dump"
docker compose exec -T db sh -c 'pg_dump -U $POSTGRES_USER -d $POSTGRES_DB -Fc -f /tmp/backup.dump'
if ($LASTEXITCODE -ne 0) { Stop-WithError "pg_dump basarisiz oldu." }
docker compose cp db:/tmp/backup.dump $file
if ($LASTEXITCODE -ne 0) { Stop-WithError "Yedek dosyasi kopyalanamadi." }
docker compose exec -T db rm -f /tmp/backup.dump | Out-Null

$size = [math]::Round((Get-Item $file).Length / 1KB, 1)
Write-Host ""
Write-Host "Hazir! Yedek: $file ($size KB)" -ForegroundColor Green
Write-Host "Simdi MacSogutma klasorunun tamamini diger bilgisayara kopyalayin"
Write-Host "ve orada kur.bat dosyasini calistirin."
