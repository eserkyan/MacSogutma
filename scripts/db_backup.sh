#!/bin/sh
# Veritabanini backups/ klasorune yedekler.  Kullanim:  sh scripts/db_backup.sh
set -e
cd "$(dirname "$0")/.."
mkdir -p backups
file="backups/hvac_$(date +%Y%m%d_%H%M%S).dump"
docker compose exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc -f /tmp/backup.dump'
docker compose cp db:/tmp/backup.dump "$file"
docker compose exec -T db rm -f /tmp/backup.dump
echo "Yedek olusturuldu: $file"
