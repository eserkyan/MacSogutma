# Yedekten veritabanini geri yukler (mevcut veriler SILINIR).
# Kullanim:  .\scripts\db_restore.ps1 backups\hvac_20260101_120000.dump
param([Parameter(Mandatory = $true)][string]$File)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)
if (-not (Test-Path $File)) { throw "Dosya bulunamadi: $File" }
docker compose up -d db
docker compose stop web worker beat
docker compose cp $File db:/tmp/restore.dump
docker compose exec -T db sh -c 'pg_restore -U $POSTGRES_USER -d $POSTGRES_DB --clean --if-exists --no-owner /tmp/restore.dump'
docker compose exec -T db rm -f /tmp/restore.dump
docker compose up -d
Write-Host "Geri yukleme tamamlandi: $File"
