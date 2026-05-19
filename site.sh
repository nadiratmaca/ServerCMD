#!/bin/bash

# --- AYARLAR ---
BASE_DIR=$(pwd)
DEFAULT_YML="${WS_WP:-/wserver/wordpress}/docker-compose.yml"

# Renkler
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# Simgeler
CHECK="✔"
ERROR="✖"
INFO="ℹ"
LINK="🔗"
CONFIG="🔍"

# Raporlama için değişkenler
FAILED_SITES=()
CONFIG_ERRORS=()
TOTAL_SITES=0
SUCCESS_COUNT=0

usage_info() {
    echo -e "${CYAN}${BOLD}DOCKER SITE MANAGER V5.5${NC}"
    echo -e "${YELLOW}Kullanım:${NC} ./site.sh [komut]"
    echo -e "${YELLOW}Komutlar:${NC} start | stop | restart | pull | remove"
    echo -e "-----------------------------------------------"
}

ACTION=$1
if [ -z "$ACTION" ]; then
    usage_info
    echo -e "${BOLD}Lütfen bir işlem seçin:${NC}"
    echo -e "1) ${GREEN}start${NC}   (up -d)"
    echo -e "2) ${YELLOW}stop${NC}    (stop)"
    echo -e "3) ${BLUE}restart${NC} (restart)"
    echo -e "4) ${CYAN}pull${NC}    (pull)"
    echo -e "5) ${RED}remove${NC}  (down)"
    echo -e "q) Çıkış"
    read -p "Seçiminiz [1-5 / q]: " choice
    case $choice in
        1) ACTION="start" ;; 2) ACTION="stop" ;; 3) ACTION="restart" ;;
        4) ACTION="pull" ;; 5) ACTION="remove" ;; q|*) exit 0 ;;
    esac
fi

case $ACTION in
    start)   DOCKER_CMD="up --force-recreate --build -d" ;;
    stop)    DOCKER_CMD="stop" ;;
    restart) DOCKER_CMD="restart" ;;
    pull)    DOCKER_CMD="pull" ;;
    remove)  DOCKER_CMD="down --remove-orphans" ;;
    *) echo -e "${RED}Hata: Geçersiz komut!${NC}"; exit 1 ;;
esac

echo -e "\n${BLUE}>>> İşlem: ${ACTION^^} | Hedef: $BASE_DIR${NC}\n"

# Klasör tarama
while read -r abs_dir; do
    [ ! -f "$abs_dir/.env" ] && continue
    
    FOLDER_NAME=$(basename "$abs_dir")
    ((TOTAL_SITES++))
    
    echo -e "${BLUE}${BOLD}================================================================================${NC}"
    echo -e "${CYAN}--> Proje: $FOLDER_NAME${NC}"
    
    (
        cd "$abs_dir" || exit 1
        
        # 1. YML Kontrolü ve Linkleme
        if [ ! -f "compose.yml" ] && [ ! -f "docker-compose.yml" ]; then
            if [ -f "$DEFAULT_YML" ]; then
                ln -s "$DEFAULT_YML" "docker-compose.yml"
                echo -e "${GREEN}${LINK} Global YML linklendi.${NC}"
            else
                echo -e "${RED}${ERROR} YML Dosyası Yok!${NC}"
                exit 1
            fi
        fi

        # 2. ÖN KONTROL (Config Check)
        echo -n -e "${YELLOW}${CONFIG} Yapılandırma kontrol ediliyor... ${NC}"
        if ! docker compose config > /dev/null 2>&1; then
            echo -e "${RED}${ERROR} HATALI!${NC}"
            exit 2 # Config hatası için özel çıkış kodu
        fi
        echo -e "${GREEN}${CHECK} OK.${NC}"

        # 3. Docker Esas Komut
        docker compose $DOCKER_CMD
    )

    # Çıkış Kodu Kontrolü
    RESULT=$?
    if [ $RESULT -eq 0 ]; then
        echo -e "${GREEN}${CHECK} ${ACTION^^} Başarılı${NC}"
        ((SUCCESS_COUNT++))
    elif [ $RESULT -eq 2 ]; then
        echo -e "${RED}${ERROR} İşlem iptal edildi: YML veya .env geçersiz!${NC}"
        CONFIG_ERRORS+=("$FOLDER_NAME")
    else
        echo -e "${RED}${ERROR} İşlem sırasında hata oluştu!${NC}"
        FAILED_SITES+=("$FOLDER_NAME")
    fi

    # 4. Yetkilendirme (Sadece başarılı start/restart modunda)
    if [ $RESULT -eq 0 ] && [[ "$ACTION" == "start" || "$ACTION" == "restart" ]]; then
        find "$abs_dir" -maxdepth 1 -name "wp*" -type d -exec chown -R 33:tape {} +
    fi

done < <(find "$BASE_DIR" -maxdepth 2 -mindepth 1 -type d \( -exec test -f '{}/.env' \; -print -prune -o -print \) | sort)

# --- FİNAL RAPORU ---
echo -e "\n\n${BLUE}${BOLD}================================================================================${NC}"
echo -e "${CYAN}${BOLD}   İŞLEM TAMAMLANDI - ÖZET RAPOR${NC}"
echo -e "${BLUE}${BOLD}================================================================================${NC}"
echo -e "Toplam Site  : $TOTAL_SITES"
echo -e "Başarılı     : ${GREEN}$SUCCESS_COUNT${NC}"
echo -e "Hatalı       : ${RED}$(( ${#FAILED_SITES[@]} + ${#CONFIG_ERRORS[@]} ))${NC}"

# Yapılandırma Hataları
if [ ${#CONFIG_ERRORS[@]} -ne 0 ]; then
    echo -e "--------------------------------------------------------------------------------"
    echo -e "${YELLOW}${BOLD}${CONFIG} YAPILANDIRMA HATASI (İşlem Yapılmadı):${NC}"
    for site in "${CONFIG_ERRORS[@]}"; do
        echo -e "${YELLOW}  ${ERROR} $site${NC}"
    done
fi

# Çalışma Zamanı Hataları
if [ ${#FAILED_SITES[@]} -ne 0 ]; then
    echo -e "--------------------------------------------------------------------------------"
    echo -e "${RED}${BOLD}${ERROR} ÇALIŞMA HATASI (İşlem Yarıda Kaldı):${NC}"
    for site in "${FAILED_SITES[@]}"; do
        echo -e "${RED}  ${ERROR} $site${NC}"
    done
fi

if [ ${#FAILED_SITES[@]} -eq 0 ] && [ ${#CONFIG_ERRORS[@]} -eq 0 ]; then
    echo -e "--------------------------------------------------------------------------------"
    echo -e "${GREEN}${CHECK} Harika! Tüm siteler sorunsuz işlendi.${NC}"
fi
echo -e "${BLUE}${BOLD}================================================================================${NC}\n"