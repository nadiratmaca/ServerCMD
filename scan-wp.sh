#!/bin/bash

# API Token'ınızı buraya sabitleyin
TOKEN="RQtmw9RidYaAX4ehu6jxDj2dz0IKx0zz3TtZHnnhrWM"
ENV_FILE=".env"

# 1. Öncelik: Komut satırından gelen parametre ($1)
if [ -n "$1" ]; then
    TARGET_URL=$1
# 2. Öncelik: .env dosyasındaki DOMAIN değişkeni
elif [ -f "$ENV_FILE" ]; then
    # .env içindeki DOMAIN=... satırını bulur ve değeri ayıklar
    TARGET_URL=$(grep '^DOMAIN=' "$ENV_FILE" | cut -d '=' -f2 | tr -d '"' | tr -d "'")
fi

# 3. Sonuç Kontrolü
if [ -z "$TARGET_URL" ]; then
    echo "❌ Hata: Hedef bulunamadı!"
    echo "Lütfen bir URL parametresi verin veya .env dosyasına DOMAIN=https://site.com ekleyin."
    exit 1
fi

# URL'nin başında http/https yoksa kontrol et ve ekle
if [[ ! $TARGET_URL =~ ^https?:// ]]; then
    TARGET_URL="https://$TARGET_URL"
fi

echo "🔍 Tarama başlatılıyor: $TARGET_URL"
echo "📂 Kaynak: $([ -n "$1" ] && echo "Parametre" || echo ".env dosyası")"
echo "--------------------------------------------------"

# Docker komutunu çalıştır
docker run --rm \
    -e WPSCAN_API_TOKEN=$TOKEN \
    wpscanteam/wpscan \
    --url "$TARGET_URL" \
    --enumerate p,t,u \
    --force --format cli

echo "--------------------------------------------------"
echo "✅ Tarama tamamlandı."