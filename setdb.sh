#!/usr/bin/env bash

DB_ROOT_PW="xaig7gi2ietoh3dooL9aeh6meTaebahNee6ace8faa6Sie0iez6uurai2Ihaafae"
DB_ROOT_USR="root"
DB_HOST="server-mariadb"

ENV_FILE=".env"

echo "WordPress DB oluşturucu"
echo "----------------------------------"

#############################################
# .env kontrol
#############################################

if [ ! -f "$ENV_FILE" ]; then
  echo ".env dosyası bulunamadı!"
  exit 1
fi

#############################################
# .env güvenli yükle (export yerine safer yöntem)
#############################################

set -a
source "$ENV_FILE"
set +a

#############################################
# değişken kontrol
#############################################

if [ -z "$DB" ] || [ -z "$DB_USER" ] || [ -z "$DB_PASS" ]; then
  echo "Eksik .env değişkenleri"
  exit 1
fi

#############################################
# iç değişken çözümleme (eval yerine güvenli)
#############################################

DB_NAME="${DB}"
USER_FINAL="${DB_USER}"
DB_PASSWORD="${DB_PASS}"

echo "DB_NAME : $DB_NAME"
echo "DB_USER : $USER_FINAL"
echo ""

#############################################
# MariaDB işlemi (Docker)
#############################################

docker exec -i "$DB_HOST" mariadb \
  -u"$DB_ROOT_USR" \
  -p"$DB_ROOT_PW" <<EOF

CREATE DATABASE IF NOT EXISTS \`$DB_NAME\`
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS '$USER_FINAL'@'%'
IDENTIFIED BY '$DB_PASSWORD';

GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$USER_FINAL'@'%';

FLUSH PRIVILEGES;

EOF

#############################################
# sonuç kontrol
#############################################

if [ $? -eq 0 ]; then
  echo ""
  echo "DB başarıyla oluşturuldu."
else
  echo ""
  echo "Hata oluştu."
fi