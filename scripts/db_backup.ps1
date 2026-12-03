# Veritabanini backups/ klasorune yedekler.  Kullanim:  .\scripts\db_backup.ps1
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)
New-Item -ItemType Directory -Force backups | Out-Null
$file = "backups/hvac_$(Get-Date -Format 'yyyyMMdd_HHmmss').dump"
docker compose exec -T db sh -c 'pg_dump -U $POSTGRES_USER -d $POSTGRES_DB -Fc -f /tmp/backup.dump'
docker compose cp db:/tmp/backup.dump $file
docker compose exec -T db rm -f /tmp/backup.dump
Write-Host "Yedek olusturuldu: $file"
