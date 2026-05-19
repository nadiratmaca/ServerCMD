#!/bin/bash

# ==============================================================================
# Amaç: 'docker compose ls' projelerini önce 'config' ile doğrulamak, sonra 
#        işleme almak ve detaylı bir hata raporu sunmak.
# ==============================================================================

# Renkler
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

# Simgeler
CHECK="✔"
PROCESS="⚙"
ERROR="✖"
SHIELD="🛡"

# Raporlama dizileri
CONFIG_ERRORS=()  # YAML/Config hatası olanlar
RUNTIME_ERRORS=() # İşlem (start/stop) sırasında hata verenler

usage() {
    echo -e "${BLUE}${BOLD}================================================================${NC}"
    echo -e "${BLUE}${BOLD}        DOCKER GLOBAL PROJECT MANAGER V2.4${NC}"
    echo -e "${BLUE}${BOLD}================================================================${NC}"
    echo -e "Kullanım: $0 [-start | -stop | -restart | -pull] [-f /path/]"
    exit 1
}

if [ $# -eq 0 ]; then usage; fi

ACTION=""
TARGET_PATH=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -start|-stop|-restart|-pull) ACTION=${1#-} ; shift ;;
        -f) TARGET_PATH="$2" ; shift 2 ;;
        *) usage ;;
    esac
done

get_project_configs() {
    if [ -n "$TARGET_PATH" ]; then
        find "$TARGET_PATH" -maxdepth 1 -name "docker-compose.yml" -o -name "compose.yml"
    else
        docker compose ls --format json | tr '}' '\n' | grep -oP '(?<="ConfigFiles":")[^"]*' | cut -d',' -f1
    fi
}

run_docker_command() {
    local config_file=$1
    local action=$2
    local project_dir=$(dirname "$config_file")

    echo -e "${BLUE}${BOLD}----------------------------------------------------------------${NC}"
    echo -e "${PROCESS} Proje: ${YELLOW}${project_dir}${NC}"
    
    if [ ! -f "$config_file" ]; then
        echo -e "${RED}${ERROR} Dosya bulunamadı: $config_file${NC}"
        CONFIG_ERRORS+=("$project_dir (Dosya Eksik)")
        return
    fi

    # 🛡 ADIM 1: Yapılandırma Kontrolü (Pre-Check)
    echo -e "${BLUE}${SHIELD} Yapılandırma kontrol ediliyor...${NC}"
    if ! docker compose -f "$config_file" config > /dev/null 2>&1; then
        echo -e "${RED}${ERROR} Yapılandırma HATALI! İşlem iptal edildi.${NC}"
        CONFIG_ERRORS+=("$project_dir")
        return
    fi

    # ⚙ ADIM 2: Aksiyonu Çalıştırma (Sadece Config sağlamsa)
    echo -e "${BLUE}${PROCESS} İşlem başlatılıyor: ${action}...${NC}"
    case $action in
        start)   docker compose -f "$config_file" up -d ;;
        stop)    docker compose -f "$config_file" down ;;
        restart) docker compose -f "$config_file" restart ;;
        pull)    docker compose -f "$config_file" pull ;;
    esac

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}${CHECK} Başarılı: ${action}${NC}"
    else
        echo -e "${RED}${ERROR} İşlem Hatalı: ${action}${NC}"
        RUNTIME_ERRORS+=("$project_dir")
    fi
}

# ANA TETİKLEYİCİ
CONFIGS=$(get_project_configs)

if [ -z "$CONFIGS" ]; then
    echo -e "${RED}${ERROR} İşlem yapılacak proje bulunamadı!${NC}"
    exit 1
fi

echo -e "${BLUE}${BOLD}==> KÜRESEL AKSİYON: ${ACTION^^}${NC}"

for config in $CONFIGS; do
    run_docker_command "$config" "$ACTION"
done

# DETAYLI RAPORLAMA BÖLÜMÜ
echo -e "\n${BLUE}${BOLD}================================================================${NC}"
echo -e "${BLUE}${BOLD}             GENEL DURUM RAPORU${NC}"
echo -e "${BLUE}${BOLD}================================================================${NC}"

# Hiç hata yoksa
if [ ${#CONFIG_ERRORS[@]} -eq 0 ] && [ ${#RUNTIME_ERRORS[@]} -eq 0 ]; then
    echo -e "${GREEN}${BOLD}${CHECK} MÜKEMMEL! Tüm projeler ve yapılandırmalar sorunsuz.${NC}"
else
    # Yapılandırma Hataları
    if [ ${#CONFIG_ERRORS[@]} -gt 0 ]; then
        echo -e "${RED}${BOLD}${ERROR} YAPILANDIRMA HATALARI (YAML):${NC}"
        for err in "${CONFIG_ERRORS[@]}"; do
            echo -e "${RED}  - $err${NC}"
        done
        echo -e "${RED}----------------------------------------------------------------${NC}"
    fi

    # Çalışma Zamanı Hataları
    if [ ${#RUNTIME_ERRORS[@]} -gt 0 ]; then
        echo -e "${YELLOW}${BOLD}${ERROR} İŞLEM HATALARI (Runtime):${NC}"
        for err in "${RUNTIME_ERRORS[@]}"; do
            echo -e "${YELLOW}  - $err${NC}"
        done
        echo -e "${YELLOW}----------------------------------------------------------------${NC}"
    fi
    
    echo -e "${BLUE}${BOLD}Öneri:${NC} YAML hatası olanlara hiç dokunulmadı. İşlem hatası"
    echo -e "alanlar için 'docker compose logs' komutunu kullanın."
fi
echo -e "${BLUE}${BOLD}================================================================${NC}"
