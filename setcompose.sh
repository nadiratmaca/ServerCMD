#!/bin/bash

# ==============================================================================
# Adı: setcompose.sh
# Amacı: Kaynak bir docker-compose.yml dosyasını tüm site dizinlerine dağıtır.
# Yapı: /www/webroot/[GRUP]/[DOMAIN]/docker-compose.yml
# ==============================================================================

SCRIPT_NAME=$(basename "$0")

# Renkler
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# Simgeler
CHECK="✔"
PROCESS="⚙"
ERROR="✖"
BACKUP="💾"

usage() {
    echo -e "${BLUE}${BOLD}================================================================${NC}"
    echo -e "  ${CYAN}DOCKER COMPOSE BULK UPDATER${NC}"
    echo -e "${BLUE}${BOLD}================================================================${NC}"
    echo -e "Kullanım: ./${SCRIPT_NAME} [KAYNAK_DOSYA_YOLU]"
    echo -e "\nÖrnek: ./${SCRIPT_NAME} /root/yeni-taslak.yml"
    echo -e "${BLUE}${BOLD}================================================================${NC}"
}

# Parametre Kontrolü
SOURCE_FILE=$1
if [ -z "$SOURCE_FILE" ] || [ ! -f "$SOURCE_FILE" ]; then
    echo -e "${RED}${ERROR} Hata: Geçerli bir kaynak dosya belirtilmedi!${NC}"
    usage
    exit 1
fi

# Raporlama Dizileri
SUCCESS_COUNT=0
FAILED_PROJECTS=()
SKIPPED_PROJECTS=()

echo -e "${BLUE}${PROCESS} Güncelleme başlatılıyor...${NC}"
echo -e "${YELLOW}Kaynak Dosya: ${SOURCE_FILE}${NC}\n"

# Tarama: 2 seviye derinlikteki klasörleri gez (Grup/Site)
# find . -maxdepth 2 -mindepth 2 -type d
while IFS= read -r dir; do
    [[ "$dir" == "." ]] && continue
    clean_dir=${dir#./}
    
    # Sadece içinde zaten docker-compose.yml olanları hedefle (Güvenlik için)
    TARGET_FILE="$dir/docker-compose.yml"
    
    if [ -f "$TARGET_FILE" ]; then
        echo -e "${CYAN}${PROCESS} Güncelleniyor: ${clean_dir}${NC}"
        
        # 1. Eski dosyayı yedekle (.bak uzantısıyla)
        cp "$TARGET_FILE" "${TARGET_FILE}.bak"
        
        # 2. Kaynak dosyayı üzerine yaz
        if cp "$SOURCE_FILE" "$TARGET_FILE"; then
            echo -e "   ${GREEN}${CHECK} Başarılı (Yedek alındı: .bak)${NC}"
            ((SUCCESS_COUNT++))
        else
            echo -e "   ${RED}${ERROR} Yazma Hatası!${NC}"
            FAILED_PROJECTS+=("$clean_dir")
        fi
    else
        # Eğer klasörde yml yoksa (boş bir klasörse veya sadece php dosyası varsa) atla
        SKIPPED_PROJECTS+=("$clean_dir")
    fi

done < <(find . -maxdepth 2 -mindepth 2 -type d | sort)

# --- FİNAL RAPORU ---
echo -e "\n${BLUE}${BOLD}================================================================${NC}"
echo -e "${BLUE}${BOLD}             GÜNCELLEME SONUÇ RAPORU${NC}"
echo -e "${BLUE}${BOLD}================================================================${NC}"

echo -e "${GREEN}${CHECK} Başarıyla Güncellenen : ${SUCCESS_COUNT}${NC}"

if [ ${#FAILED_PROJECTS[@]} -gt 0 ]; then
    echo -e "${RED}${ERROR} Hata Veren Projeler  : ${#FAILED_PROJECTS[@]}${NC}"
    for p in "${FAILED_PROJECTS[@]}"; do echo -e "  - $p"; done
fi

if [ ${#SKIPPED_PROJECTS[@]} -gt 0 ]; then
    echo -e "${YELLOW}${BOLD}ℹ Atlanan (YML bulunamadı): ${#SKIPPED_PROJECTS[@]}${NC}"
    # Atlananları çok fazlaysa listelemeyelim, istersen buraya ekleyebilirsin.
fi

echo -e "${BLUE}${BOLD}================================================================${NC}"
echo -e "${YELLOW}${BOLD}Not:${NC} Değişikliklerin devreye girmesi için site-start.sh -restart"
echo -e "komutunu kullanmayı unutmayın."