#!/bin/bash

###############################################################################
# AMAÇ VE İŞLEV:
#   Bu betik, belirtilen hedef sunucuların (IP/Domain) TCP portlarına erişimi
#   test eder. Tarama esnasında anlık durum çıktısı verirken, tarama sonunda
#   erişilemeyen (başarısız) tüm hedefleri toplu bir rapor halinde listeler.
#
# KULLANIM ŞEKLİ:
#   1. Dosya ile:
#      ./script_adi.sh -f portlist.txt [-t timeout]
#   2. Tekil satır ile:
#      ./script_adi.sh "domain/ip:port1,port2" [-t timeout]
#
# BAĞIMLILIKLAR / ORTAM GEREKSİNİMLERİ:
#   - GNU/Linux ortamı, Bash kabuğu (v4+) ve 'timeout' komutu.
#
# KULLANIM ÖRNEKLERİ:
#   ./port_scanner.sh -f portlist.txt -t 5
#   ./port_scanner.sh google.com:80,443
###############################################################################

# Renk Tanımlamaları
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # Renk Yok
BOLD='\033[1m'

# Varsayılan Değerler
TIMEOUT=5

# Başarısız taramaları hafızada tutacak dizi (Array)
FAILED_ERRORS=()

# Yardım Menüsü
usage() {
    echo -e "${BOLD}Kullanım:${NC}"
    echo "  Dosya ile: $0 -f portlist.txt [-t timeout]"
    echo "  Tekil satır ile: $0 \"domain/ip:port1,port2\" [-t timeout]"
    echo ""
    echo -e "${BOLD}Örnekler:${NC}"
    echo "  $0 -f targets.txt -t 5"
    echo "  $0 malta.apron5.com:80,443,22"
    exit 1
}

scan_target() {
    local target_line=$1
    local time_limit=$2

    # Satır sonundaki '#' karakterini ve sonrasındaki açıklamayı temizle
    local clean_line=$(echo "$target_line" | cut -d'#' -f1 | xargs)
    
    # Eğer temizleme sonrası satır boş kaldıysa işlemi atla
    [[ -z "$clean_line" ]] && return

    local host=$(echo "$clean_line" | awk -F':' '{print $1}')
    local ports=$(echo "$clean_line" | awk -F':' '{print $2}' | tr ',' ' ')

    # Wildcard (*) temizleme (TCP soket bağlantısı uyumluluğu için)
    host="${host#\*.}"

    echo -e "\n${BOLD}Hedef: $host${NC} (Zaman Aşımı: ${time_limit}s)"
    echo "------------------------------------------"

    for port in $ports; do
        # Port numarasının sadece sayısal karakterlerden oluştuğunu doğrula
        if [[ ! "$port" =~ ^[0-9]+$ ]]; then
            continue
        fi

        # Bash yerleşik TCP kontrolü
        timeout "$time_limit" bash -c "echo > /dev/tcp/$host/$port" 2>/dev/null
        
        if [ $? -eq 0 ]; then
            echo -e "[✅] Port $port: ${GREEN}ERİŞİLEBİLİR (BAŞARILI)${NC}"
        else
            echo -e "[❌] Port $port: ${RED}ERİŞİLEMEZ (BAŞARISIZ)${NC}"
            # Başarısız sonucu listeye ekle
            FAILED_ERRORS+=("$host:$port")
        fi
    done
}

# Parametreleri İşle
FILE_MODE=false
SINGLE_LINE=""

while [[ "$#" -gt 0 ]]; do
    case $1 in
        -f|--file) FILE_PATH="$2"; FILE_MODE=true; shift ;;
        -t|--timeout) TIMEOUT="$2"; shift ;;
        *:*) SINGLE_LINE="$1" ;;
        -h|--help) usage ;;
    esac
    shift
done

# Çalıştırma Mantığı
if [ "$FILE_MODE" = true ]; then
    if [[ ! -f "$FILE_PATH" ]]; then
        echo -e "${RED}Hata: Dosya bulunamadı!${NC} ($FILE_PATH)"
        exit 1
    fi
    while IFS= read -r line || [[ -n "$line" ]]; do
        # Boş satırları ve tamamen yorum satırı olanları (# ile başlayan) atla
        [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue 
        scan_target "$line" "$TIMEOUT"
    done < "$FILE_PATH"
elif [[ -n "$SINGLE_LINE" ]]; then
    scan_target "$SINGLE_LINE" "$TIMEOUT"
else
    usage
fi

echo -e "\n------------------------------------------"
echo -e "${BOLD}Tarama tamamlandı.${NC}"

# Hata / Erişim Sorunu Yaşayanları Raporla
echo -e "\n=========================================="
if [ ${#FAILED_ERRORS[@]} -eq 0 ]; then
    echo -e "${GREEN}${BOLD}Tüm erişim testleri başarıyla tamamlandı! Hatalı port bulunamadı.${NC}"
else
    echo -e "${RED}${BOLD}ERİŞİM SORUNU YAŞAYAN HEDEFLER/PORTLAR:${NC}"
    echo "------------------------------------------"
    for failed in "${FAILED_ERRORS[@]}"; do
        echo -e "${RED}[❌] $failed${NC}"
    done
fi
echo -e "==========================================\n"