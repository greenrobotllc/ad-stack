#!/usr/bin/env bash
# Nightly backup: both databases + uploaded creatives, kept locally and (optionally) off-site.
# cron:  15 3 * * *  /home/deploy/ad-stack/scripts/backup.sh >> /home/deploy/backup.log 2>&1
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; source .env; set +a

stamp=$(date -u +%Y%m%dT%H%M%SZ)
dir="backups/$stamp"
mkdir -p "$dir"
chmod 700 backups

for db in adserver adnetwork; do
  docker compose exec -T mysql sh -c \
    "MYSQL_PWD=\"\$MYSQL_ROOT_PASSWORD\" mysqldump -uroot --single-transaction --routines --quick $db" \
    | gzip -9 > "$dir/$db.sql.gz"
done
docker compose run --rm --no-deps -v "$PWD/$dir:/backup" adnetwork \
  tar czf /backup/adnetwork-storage.tgz -C /app/storage app/public

if [[ -n "${BACKUP_REMOTE:-}" ]]; then
  rclone copy "$dir" "$BACKUP_REMOTE/$stamp"
  rclone delete --min-age "${BACKUP_KEEP_DAYS:-14}d" "$BACKUP_REMOTE"
fi
find backups -mindepth 1 -maxdepth 1 -type d -mtime "+${BACKUP_KEEP_DAYS:-14}" -exec rm -rf {} +
echo "backup $stamp ok"
