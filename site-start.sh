#!/bin/bash

# ==============================================================================
# Adı: site-start.sh
# Versiyon: 5.2
# Özellik: Merkezi YML linkleme, Proje adı izolasyonu ve Tablo hizalama düzeltmesi.
# ==============================================================================


# --- AYARLAR ---
BASE_DIR=$(pwd)

# Renkler
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}>>> Docker Projeleri Taranıyor: $BASE_DIR${NC}\n"

# Derinlik kontrolü ve tarama
# 1. seviyede bulursa içeri dalmaz (prune), bulamazsa 2. seviyeye bakar.
find "$BASE_DIR" -maxdepth 2 -mindepth 1 -type d \( -exec test -f '{}/docker-compose.yml' -o -f '{}/compose.yml' \; -print -prune -o -print \) | sort | while read -r abs_dir; do
    
    # Sadece içinde compose dosyası olan klasörleri işle
    if [ -f "$abs_dir/docker-compose.yml" ]; then
        yml_path="docker-compose.yml"
    elif [ -f "$abs_dir/compose.yml" ]; then
        yml_path="compose.yml"
    else
        # Eğer bu klasörde YML yoksa (find'ın prune etmediği boş bir 1. seviye klasör olabilir) atla
        continue
    fi

    # Klasör adından proje adı oluştur (domain.com -> domain_com)
    proj_name=$(basename "$abs_dir" | tr '.' '_')
    
    echo -e "${BLUE}» İşlem Yapılıyor:${NC} ${abs_dir#$BASE_DIR/} ${YELLOW}[$yml_path]${NC}"
    
    # Klasöre gir ve komutu çalıştır
    (
        cd "$abs_dir" || exit
        # Proje adını (-p) vererek noktaların hata vermesini önlüyoruz
        docker compose -p "$proj_name" up -d
    )
    
    if [ $? -eq 0 ]; then
        echo -e "   ${GREEN}✔ Başarılı${NC}"
    else
        echo -e "   ${RED}✖ Hata Oluştu!${NC}"
    fi
    echo "-----------------------------------------------"

done

echo -e "\n${GREEN}>>> Tüm işlemler tamamlandı.${NC}"





































# SCRIPT_NAME=$(basename "$0")

# # --- MERKEZİ DEĞİŞKENLER ---
# # WR: Web Root dizini (/www/webroot)
# # WS_WP: WordPress şablon dizini (/wserver/wordpress)
# BASE_DIR="${WR:-/www/webroot}"
# DEFAULT_YML="${WS_WP:-/wserver/wordpress}/docker-compose.yml"

# # Renk Tanımlamaları
# GREEN='\033[0;32m'
# BLUE='\033[0;34m'
# YELLOW='\033[1;33m'
# RED='\033[0;31m'
# BOLD='\033[1m'
# CYAN='\033[0;36m'
# NC='\033[0m' # Renk Sıfırlama

# # Simgeler
# CHECK="✔"
# ERROR="✖"
# CENTRAL="💠"
# LINK="🔗"

# usage() {
#     echo -e "${BLUE}${BOLD}================================================================${NC}"
#     echo -e "  ${CYAN}DOCKER SITE MANAGER V5.2${NC}"
#     echo -e "${BLUE}${BOLD}================================================================${NC}"
#     echo -e "Kullanım: ${SCRIPT_NAME} [-start | -stop | -restart | -pull]"
#     echo -e "\n${YELLOW}Bilgi:${NC} .env olan dizinlere merkezi YML linklenir."
#     echo -e "${BLUE}${BOLD}================================================================${NC}"
#     exit 1
# }

# # Parametre Ayıklama
# ACTION=""
# DOCKER_ACTION=""
# while [[ $# -gt 0 ]]; do
#     case $1 in
#         -start)   ACTION="START"; DOCKER_ACTION="up -d" ; shift ;;
#         -stop)    ACTION="STOP";  DOCKER_ACTION="down" ; shift ;;
#         -restart) ACTION="RESTART"; DOCKER_ACTION="restart" ; shift ;;
#         -pull)    ACTION="PULL"; DOCKER_ACTION="pull" ; shift ;;
#         *) usage ;;
#     esac
# done

# # --- BAŞLIK ---
# if [ -z "$ACTION" ]; then
#     echo -e "\n${BOLD}${CYAN}🔍 SİTE DURUM RAPORU${NC}"
#     echo -e "${BLUE}----------------------------------------------------------------------------------------------------${NC}"
#     # Başlıklar için printf (Hizalama için renk kodları dışında tutulmalı)
#     printf "%-40s | %-12s | %-30s\n" "PROJE DİZİNİ" "YML TIPI" "KONTEYNERLAR"
#     echo -e "${BLUE}----------------------------------------------------------------------------------------------------${NC}"
# fi

# # --- TARAMA VE İŞLEM DÖNGÜSÜ ---
# find "$BASE_DIR" -maxdepth 2 -mindepth 2 -type d | sort | while IFS= read -r abs_dir; do
    
#     # 🛡 Filtre: Sadece içinde .env olan klasörleri gerçek site kabul et
#     if [ ! -f "$abs_dir/.env" ]; then
#         continue
#     fi

#     clean_dir=${abs_dir#$BASE_DIR/}
#     # Proje adındaki noktaları temizle (Docker uyumu için)
#     proj_name=$(basename "$abs_dir" | tr '.' '_')
    
#     yml_path=""
#     yml_type_label=""

#     # 1. Klasörde YML/Link kontrolü veya oluşturma
#     if [ -f "$abs_dir/docker-compose.yml" ] || [ -f "$abs_dir/compose.yml" ]; then
#         yml_path=$( [ -f "$abs_dir/docker-compose.yml" ] && echo "$abs_dir/docker-compose.yml" || echo "$abs_dir/compose.yml" )
        
#         if [ -L "$yml_path" ]; then
#             yml_type_label="LİNK $CENTRAL"
#             yml_color="$YELLOW"
#         else
#             yml_type_label="ÖZEL $CHECK"
#             yml_color="$GREEN"
#         fi
#     else
#         # YML yoksa linkle
#         if [ -f "$DEFAULT_YML" ]; then
#             ln -s "$DEFAULT_YML" "$abs_dir/docker-compose.yml"
#             yml_path="$abs_dir/docker-compose.yml"
#             yml_type_label="Y.LİNK $LINK"
#             yml_color="$CYAN"
#         else
#             yml_type_label="YOK $ERROR"
#             yml_color="$RED"
#         fi
#     fi

#     if [ -z "$ACTION" ]; then
#         # --- LİSTELEME MODU ---
#         if [ -n "$yml_path" ]; then
#             # Klasöre girip durumu alıyoruz
#             ps_output=$(cd "$abs_dir" && docker compose -p "$proj_name" ps --format "{{.Name}} ({{.Status}})" 2>/dev/null | xargs)
            
#             if [ -z "$ps_output" ]; then
#                 ct_status="Durduruldu"
#                 ct_color="$RED"
#             else
#                 ct_status="${ps_output:0:50}" # 50 karakterle sınırla
#                 ct_color="$GREEN"
#             fi
#         else
#             continue
#         fi

#         # ÇIKTI HİZALAMA (printf %b kullanarak renkleri yorumlatıyoruz)
#         printf "%-40s | %b%-12s%b | %b%-30s%b\n" \
#                "$clean_dir" \
#                "$yml_color" "$yml_type_label" "$NC" \
#                "$ct_color" "$ct_status" "$NC"
        
#     else
#         # --- AKSİYON MODU ---
#         if [ -n "$yml_path" ]; then
#             echo -e "${BLUE}» [${ACTION}] İşlem: ${YELLOW}$clean_dir${NC}"
#             (
#                 cd "$abs_dir" || exit
#                 docker compose -p "$proj_name" $DOCKER_ACTION
#             )
#             [ $? -eq 0 ] && echo -e "   ${GREEN}${CHECK} Başarılı${NC}" || echo -e "   ${RED}${ERROR} Hata Oluştu!${NC}"
#         fi
#     fi
# done

# if [ -z "$ACTION" ]; then
#     echo -e "${BLUE}----------------------------------------------------------------------------------------------------${NC}\n"
# fi






