#!/bin/bash

# Fonksiyon: Docker stats verilerini sıralı getirir
# $1: Sıralama kriteri (2 = CPU, 3 = Memory)
# $2: Limit (Satır sayısı)
# $3: Başlık metni
get_stats() {
    local col=$1
    local limit=$2
    local label=$3

    echo -e "\n--- EN YÜKSEK $limit $label TÜKETİMİ ---"
    # Başlığı yazdır
    docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}" | head -n 1
    # Verileri sırala ve limit kadar getir
    docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}" | sort -k "$col" -h -r | head -n "$limit"
}

# Parametre kontrolü
MODE=$1
COUNT=${2:-10} # İkinci parametre yoksa varsayılan 10

if [ -z "$MODE" ]; then
    # Parametre verilmediyse hem CPU hem MEM için ilk 10'u getir
    get_stats 2 10 "CPU"
    get_stats 3 10 "MEMORY"
elif [ "$MODE" == "cpu" ]; then
    get_stats 2 "$COUNT" "CPU"
elif [ "$MODE" == "mem" ]; then
    get_stats 3 "$COUNT" "MEMORY"
else
    echo "Hata: Geçersiz parametre!"
    echo "Kullanım: $0 [cpu|mem] [sayı]"
    echo "Örnek: $0 mem 5"
    exit 1
fi

