#!/bin/bash

# Renk tanımlamaları
GREEN='\033[0;32m'
ORANGE='\033[0;33m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
NC='\033[0m' 

# Hedef dizini belirle
TARGET_DIR="${1:-.}"
# Mutlak yolu al
ABS_TARGET_DIR=$(realpath "$TARGET_DIR")

echo -e "${BLUE}--- Renk Gruplandırmalı Domain Kontrolü ---${NC}"
echo -e "Tarama Başlangıcı: ${YELLOW}$ABS_TARGET_DIR${NC}"
echo "----------------------------------------------------"

# Kontrol Fonksiyonu
check_url() {
    local folder_path=$1
    local folder_name=$(basename "$folder_path")
    local url=""

    # Gizli klasörleri atla
    if [[ "$folder_name" == .* ]]; then return; fi
    # Sadece nokta içeren klasörleri işleme al
    if [[ "$folder_name" != *.* ]]; then return; fi

    # Domain Dönüştürme Mantığı
    if [[ "$folder_name" =~ \.[^.]+- ]]; then
        main_part="${folder_name%-*}"
        sub_part="${folder_name##*-}"
        url="https://$sub_part.$main_part"
    else
        url="https://$folder_name"
    fi

    echo -e "${MAGENTA}Yol:${NC} $folder_path"
    echo -ne "${BLUE}URL:${NC} $url ... "

    status=$(curl -I -k -s -o /dev/null -w "%{http_code}" --connect-timeout 5 "$url")

    if [[ "$status" =~ ^2 ]]; then
        echo -e "${GREEN}[OK] HTTP $status${NC}"
    elif [[ "$status" =~ ^3 ]]; then
        echo -e "${ORANGE}[REDIRECT] HTTP $status${NC}"
    elif [[ "$status" =~ ^4 ]]; then
        echo -e "${YELLOW}[UYARI] HTTP $status${NC}"
    else
        echo -e "${RED}[HATA] HTTP $status${NC}"
    fi
    echo -e "${BLUE}----------------------------------------------------${NC}"
}

# 1. Önce hedef klasörün kendisini kontrol et (Eğer bir domainse)
check_url "$ABS_TARGET_DIR"

# 2. Sonra alt klasörleri tara (Derinlik 1-3 arası)
find "$ABS_TARGET_DIR" -maxdepth 3 -mindepth 1 -type d -name "*.*" -not -path '*/.*' | sort | while read -r sub_folder; do
    check_url "$sub_folder"
done

echo -e "${BLUE}Tarama tamamlandı.${NC}"