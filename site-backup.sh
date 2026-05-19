#!/bin/bash

# --- AYARLAR ---
CENTRAL_DB_CONTAINER="server-mariadb"

# --- RENKLER ---
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

CHECK="✔"
DB_ICON="🗄"
FILE_ICON="📦"
TIME_ICON="📅"

echo -e "${BLUE}${BOLD}================================================================================${NC}"
echo -e "${CYAN}${BOLD}   WORDPRESS SITE PACKAGER (MARIADB-DUMP) v9.0 ${NC}"
echo -e "${BLUE}${BOLD}================================================================================${NC}"

# 1. ADIM: Dosya Kontrolü
if [ ! -f "docker-compose.yml" ] && [ ! -f "compose.yml" ]; then
    echo -e "${RED}${BOLD}✖ HATA: docker-compose.yml bulunamadı!${NC}"
    exit 1
fi

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
DOMAIN=$(basename "$PWD")
BACKUP_NAME="${DOMAIN}_${TIMESTAMP}.tar.gz"
SQL_DUMP="db_backup_${TIMESTAMP}.sql"

echo -e "${YELLOW}${TIME_ICON} Proje:${NC} ${BOLD}$DOMAIN${NC}"

# 2. ADIM: Bilgileri Docker Compose Config'den Çekme
echo -e "${BLUE}🔍 Yapılandırma çözümleniyor...${NC}"
COMPOSE_CONFIG=$(docker compose config)

DB_NAME=$(echo "$COMPOSE_CONFIG" | grep "WORDPRESS_DB_NAME:" | head -1 | sed 's/.*WORDPRESS_DB_NAME:[[:space:]]*//;s/[[:space:]]*$//;s/^["'\'']//;s/["'\'']$//')
DB_USER=$(echo "$COMPOSE_CONFIG" | grep "WORDPRESS_DB_USER:" | head -1 | sed 's/.*WORDPRESS_DB_USER:[[:space:]]*//;s/[[:space:]]*$//;s/^["'\'']//;s/["'\'']$//')
DB_PASS=$(echo "$COMPOSE_CONFIG" | grep "WORDPRESS_DB_PASSWORD:" | head -1 | sed 's/.*WORDPRESS_DB_PASSWORD:[[:space:]]*//;s/[[:space:]]*$//;s/^["'\'']//;s/["'\'']$//')

if [ -z "$DB_NAME" ] || [ -z "$DB_PASS" ]; then
    echo -e "${RED}✖ HATA: Veritabanı bilgileri okunamadı!${NC}"
    exit 1
fi

echo -e "${GREEN}${CHECK} Veritabanı: $DB_NAME${NC}"
echo -e "${GREEN}${CHECK} Kullanıcı  : $DB_USER${NC}"

# 3. ADIM: Veritabanı Dump (Doğrulanmış mariadb-dump komutu)
echo -e "\n${BLUE}${DB_ICON} Veritabanı yedeği alınıyor (mariadb-dump)...${NC}"

if docker exec "$CENTRAL_DB_CONTAINER" mariadb-dump -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" > "$SQL_DUMP"; then
    echo -e "${GREEN}${CHECK} SQL Dump başarıyla oluşturuldu.${NC}"
else
    echo -e "${RED}✖ HATA: Veritabanı yedeği alınamadı!${NC}"
    rm -f "$SQL_DUMP"
    exit 1
fi

# 4. ADIM: Paketleme
echo -e "\n${BLUE}${FILE_ICON} Dosyalar paketleniyor...${NC}"

# wp klasöründeki kök dosyaları güvenli bir şekilde al
WP_FILES=""
if [ -d "wp" ]; then
    WP_FILES=$(find wp -maxdepth 1 -type f 2>/dev/null)
fi

tar -czf "$BACKUP_NAME" \
    .env \
    docker-compose.yml \
    wp-config-site.php \
    wp-plugins \
    wp-uploads \
    "$SQL_DUMP" \
    $WP_FILES

if [ $? -eq 0 ]; then
    echo -e "\n${GREEN}${BOLD}${CHECK} PAKETLEME BAŞARIYLA TAMAMLANDI!${NC}"
    echo -e "${BLUE}${BOLD}--------------------------------------------------------------------------------${NC}"
    echo -e "${CYAN}Paket Adı: ${NC}${BOLD}$BACKUP_NAME${NC}"
    echo -e "${CYAN}Boyut:     ${NC}$(du -sh "$BACKUP_NAME" | awk '{print $1}')"
    echo -e "${BLUE}${BOLD}--------------------------------------------------------------------------------${NC}"
else
    echo -e "${RED}✖ HATA: Paketleme sırasında bir sorun oluştu!${NC}"
fi

# 5. ADIM: Temizlik
rm -f "$SQL_DUMP"
echo -e "${YELLOW}ℹ Geçici SQL dosyası silindi.${NC}\n"