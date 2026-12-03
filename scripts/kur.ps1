# Projeyi bu bilgisayarda kurar / calistirir.
# - Docker Desktop'i gerekirse baslatir
# - .env yoksa .env.example'dan olusturur
# - Servisleri build edip acar (migration otomatik)
# - Veritabani BOSSA backups\ icindeki en yeni yedegi otomatik geri yukler
#   (dolu veritabaninin uzerine asla yazmaz)
param([switch]$NoBrowser)
# Docker ilerleme mesajlarini stderr'e yazar; hatalar $LASTEXITCODE ile kontrol edilir.
$ErrorActionPreference = "Continue"
Set-Location (Split-Path $PSScriptRoot -Parent)
. "$PSScriptRoot\_ortak.ps1"

Initialize-Docker

Write-Step "Mevcut kurulum ve port kontrol ediliyor..."
Assert-NoOtherInstall
Assert-WebPortFree

if (-not (Test-Path ".env")) {
    Write-Step ".env bulunamadi, .env.example kopyalaniyor..."
    Copy-Item ".env.example" ".env"
}

Write-Step "Servisler build edilip aciliyor (ilk kurulumda birkac dakika surebilir)..."
docker compose up --build -d
if ($LASTEXITCODE -ne 0) { Stop-WithError "docker compose up basarisiz oldu. Kontrol: docker compose logs" }
Wait-ServiceHealthy "db"

$port = Get-WebPort
$url = "http://localhost:$port/"

Write-Step "Web arayuzu ve migration bekleniyor..."
$ready = $false
for ($i = 0; $i -lt 90; $i++) {
    try {
        $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 3
        if ($r.StatusCode -eq 200) { $ready = $true; break }
    } catch { }
    Start-Sleep -Seconds 2
}
if (-not $ready) { Stop-WithError "Web arayuzu acilmadi. Kontrol: docker compose logs web" }

# Veritabani bos mu? (kullanici, firma ve test kaydi yoksa bos sayilir)
$check = 'from django.contrib.auth.models import User; from apps.companies.models import Company; from apps.tests.models import TestRecord; print(''ROWS=%d'' % (User.objects.count() + Company.objects.count() + TestRecord.objects.count()))'
$out = docker compose exec -T web python manage.py shell -c $check 2>$null | Select-String "ROWS=(\d+)"
if (-not $out) { Stop-WithError "Veritabani durumu okunamadi. Kontrol: docker compose logs web" }
$rows = [int]$out.Matches[0].Groups[1].Value

$latest = $null
if (Test-Path "backups") {
    $latest = Get-ChildItem "backups" -Filter "*.dump" | Sort-Object Name -Descending | Select-Object -First 1
}

if ($rows -eq 0 -and $latest) {
    Write-Step "Veritabani bos; yedek geri yukleniyor: $($latest.Name)"
    docker compose stop web worker beat
    docker compose cp $latest.FullName db:/tmp/restore.dump
    if ($LASTEXITCODE -ne 0) { Stop-WithError "Yedek dosyasi kopyalanamadi." }
    docker compose exec -T db sh -c 'pg_restore -U $POSTGRES_USER -d $POSTGRES_DB --clean --if-exists --no-owner /tmp/restore.dump'
    if ($LASTEXITCODE -ne 0) { Write-Host "Uyari: pg_restore bazi uyarilar verdi; veriler yine de yuklenmis olabilir." -ForegroundColor Yellow }
    docker compose exec -T db rm -f /tmp/restore.dump | Out-Null
    docker compose up -d
    Write-Host "Yedek geri yuklendi." -ForegroundColor Green
} elseif ($rows -gt 0) {
    Write-Host "Veritabaninda zaten veri var; yedek geri yuklenmedi."
    if ($latest) { Write-Host "Yine de yuklemek isterseniz: .\scripts\db_restore.ps1 backups\$($latest.Name)" }
} else {
    Write-Host "Yedek bulunamadi; bos veritabani ile baslatildi."
    Write-Host "Demo veri icin: docker compose exec web python manage.py seed_demo_data"
}

Write-Host ""
Write-Host "Kurulum tamam! Uygulama: $url" -ForegroundColor Green
if (-not $NoBrowser) { Start-Process $url }
