#!/bin/bash

BASE="/WEBServer"
WWW="$BASE/www"
BACKUP="$BASE/backup"
DATE=$(date +%F)

FILES_BACKUP="$BACKUP/files/$DATE"
DB_BACKUP="$BACKUP/db/$DATE"
LOG="$BACKUP/logs/backup-$DATE.log"

RETENTION=7

mkdir -p "$FILES_BACKUP"
mkdir -p "$DB_BACKUP"
mkdir -p "$BACKUP/logs"

log() {
echo "$(date '+%F %T') | $1" | tee -a "$LOG"
}

log "==== BACKUP START ===="


backup_site () {

SITE_PATH="$1"
SITE_NAME=$(basename "$SITE_PATH")

log "SITE: $SITE_NAME"

cd "$SITE_PATH" || return

FILES=()

[ -f ".env" ] && FILES+=(".env")
[ -f "docker-compose.yml" ] && FILES+=("docker-compose.yml")
[ -f "wp-config-site.php" ] && FILES+=("wp-config-site.php")
[ -d "wp-uploads" ] && FILES+=("wp-uploads")
[ -d "wp-plugins" ] && FILES+=("wp-plugins")
[ -d "wp-themes" ] && FILES+=("wp-themes")

if [ ${#FILES[@]} -gt 0 ]; then

FILE_NAME="${SITE_NAME}_${DATE}.tar.gz"

log "FILE BACKUP START"

tar czf "$FILES_BACKUP/$FILE_NAME" "${FILES[@]}"

log "FILE BACKUP OK -> $FILE_NAME"

fi


if [ -f ".env" ]; then

DB_NAME=$(grep DB_NAME .env | cut -d '=' -f2)
DB_USER=$(grep DB_USER .env | cut -d '=' -f2)
DB_PASS=$(grep DB_PASSWORD .env | cut -d '=' -f2)
DB_HOST=$(grep DB_HOST .env | cut -d '=' -f2)

if [ ! -z "$DB_NAME" ]; then

DB_FILE="${SITE_NAME}_${DATE}.sql.gz"

log "DB BACKUP START"

mysqldump \
-h"$DB_HOST" \
-u"$DB_USER" \
-p"$DB_PASS" \
"$DB_NAME" \
| gzip > "$DB_BACKUP/$DB_FILE"

log "DB BACKUP OK -> $DB_FILE"

fi

fi

}


for CUSTOMER in "$WWW"/*; do

[ -d "$CUSTOMER" ] || continue

for SITE in "$CUSTOMER"/*; do

[ -d "$SITE" ] || continue

backup_site "$SITE"

done

done


log "OLD BACKUPS CLEANING"

find "$BACKUP/files" -maxdepth 1 -type d -mtime +$RETENTION -exec rm -rf {} \;
find "$BACKUP/db" -maxdepth 1 -type d -mtime +$RETENTION -exec rm -rf {} \;

log "==== BACKUP END ===="