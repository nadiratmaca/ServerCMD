#!/bin/bash

# ==============================================================================
# Amaç: Klasöre girerek yerel veya linklenmiş YML ile projeyi yönetmek.
# Özellik: Ayrıntılı görsel çıktı, otomatik linkleme ve yetki kontrolü.
# Kullanım: ./site.sh [-rebuild]
# ==============================================================================

# --- DİZİN VE ŞABLON TANIMLAMALARI ---
DEFAULT_YML="${WS_WP:-/wserver/wordpress}/docker-compose.yml"

# Renk ve Biçim Tanımlamaları
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

# Simgeler
CHECK="✔"
INFO="ℹ"
ERROR="✖"
CLEAN="🧹"
DOWNLOAD="⬇"
FIX="🔧"
LINK="🔗"

echo -e "${BLUE}${BOLD}================================================================================${NC}"
echo -e "${BLUE}${BOLD}   DOCKER SITE MANAGER - DİZİN: $(basename "$PWD")${NC}"
echo -e "${BLUE}${BOLD}================================================================================${NC}"

# 1. Adım: .env Dosyası Kontrolü
if [ ! -f .env ]; then
    echo -e "${YELLOW}${INFO} .env dosyası bulunamadı. Boş bir dosya oluşturuluyor...${NC}"
    touch .env
else
    echo -e "${GREEN}${CHECK} .env dosyası mevcut.${NC}"
fi

# 2. Adım: Docker Compose Dosya Varlığı ve Linkleme
echo -e "${BLUE}--> Compose dosya varlığı kontrol ediliyor...${NC}"
if [ ! -f "compose.yml" ] && [ ! -f "docker-compose.yml" ]; then
    echo -e "${YELLOW}${INFO} Yerel YML bulunamadı! Global dosyadan link oluşturuluyor...${NC}"
    
    if [ -f "$DEFAULT_YML" ]; then
        ln -s "$DEFAULT_YML" "docker-compose.yml"
        echo -e "${GREEN}${LINK} Sembolik link başarıyla oluşturuldu: $DEFAULT_YML${NC}"
    else
        echo -e "${RED}${ERROR} [HATA] Global YML dosyası bulunamadı!${NC}"
        exit 1
    fi
fi

# Dosya tipi saptama
COMPOSE_FILE="docker-compose.yml"
[ -f "compose.yml" ] && COMPOSE_FILE="compose.yml"

YML_TYPE="ÖZEL"
[ -L "$COMPOSE_FILE" ] && YML_TYPE="LİNK (GLOBAL) $LINK"

echo -e "${GREEN}${CHECK} Kullanılan Dosya: $COMPOSE_FILE [$YML_TYPE]${NC}"

# 3. Adım: Yapılandırma Doğrulanıyor
echo -e "${BLUE}--> Yapılandırma doğrulanıyor...${NC}"
if ! docker compose config > /dev/null 2>&1; then
    echo -e "${RED}${ERROR} [HATA] Yapılandırma geçersiz!${NC}"
    docker compose config
    exit 1
fi
echo -e "${GREEN}${CHECK} Yapılandırma doğrulandı.${NC}"

# 4. Adım: Mount Hatalarını Düzeltme
TARGET_CONFIG="./pma/config.inc.php"
if [ -d "$TARGET_CONFIG" ]; then
    echo -e "${YELLOW}${FIX} [UYARI] $TARGET_CONFIG bir klasör olarak saptanmış! Düzeltiliyor...${NC}"
    rm -rf "$TARGET_CONFIG"
    mkdir -p "$(dirname "$TARGET_CONFIG")"
    touch "$TARGET_CONFIG"
fi

# 5. Adım: Parametre Kontrolü
REBUILD_MODE=false
if [[ "$1" == "-rebuild" ]]; then
    REBUILD_MODE=true
    echo -e "${YELLOW}${BOLD}${DOWNLOAD} REBUILD MODU AKTİF${NC}"
fi

# 6. Adım: Servisleri Durdurma
echo -e "${RED}${CLEAN}--> Eski konteynerler durduruluyor...${NC}"
docker compose down --remove-orphans

# 7. Adım: Pull İşlemleri
if [ "$REBUILD_MODE" = true ]; then
    echo -e "${BLUE}${DOWNLOAD}--> Güncel imajlar çekiliyor...${NC}"
    docker compose pull
    docker image prune -f
fi

# 8. Adım: Servisleri Başlatma
echo -e "${BLUE}--> Konteynerler ayağa kaldırılıyor...${NC}"
docker compose up --force-recreate --build -d

if [ $? -eq 0 ]; then
    echo -e "${GREEN}${CHECK} Servisler başarıyla başlatıldı!${NC}"
else
    echo -e "${RED}${ERROR} Başlatma sırasında hata oluştu!${NC}"
    exit 1
fi

# 9. Adım: Dosya Yetkilendirmeleri
echo -e "${YELLOW}--> Dosya yetkileri kontrol ediliyor...${NC}"
find . -maxdepth 1 -name "wp*" -type d | sort | while read -r folder; do
    chown -R 33:tape "$folder"
    echo -e "${GREEN}  [OK] $folder yetkilendirildi.${NC}"
done

# 10. Adım: Durum Özeti (İstediğin PS çıktısı)
echo -e "\n${BLUE}${BOLD}--> Mevcut Konteyner Durumu:${NC}"
echo -e "${BLUE}--------------------------------------------------------------------------------${NC}"
docker compose ps
echo -e "${BLUE}--------------------------------------------------------------------------------${NC}"
echo -e "${GREEN}${BOLD}${CHECK} İŞLEM TAMAMLANDI!${NC}"