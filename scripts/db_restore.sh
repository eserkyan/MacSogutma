#!/bin/sh
# Yedekten veritabanini geri yukler (mevcut veriler SILINIR).
# Kullanim:  sh scripts/db_restore.sh backups/hvac_20260101_120000.dump
set -e
[ -f "$1" ] || { echo "Kullanim: $0 <yedek.dump>"; exit 1; }
file="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
cd "$(dirname "$0")/.."
docker compose up -d db
docker compose stop web worker beat
docker compose cp "$file" db:/tmp/restore.dump
docker compose exec -T db sh -c 'pg_restore -U "$POSTGRES_USER" -d "$POSTGRES_DB" --clean --if-exists --no-owner /tmp/restore.dump'
docker compose exec -T db rm -f /tmp/restore.dump
docker compose up -d
echo "Geri yukleme tamamlandi: $1"
