#!/bin/bash

# Nginx Proxy Manager API bilgileri
NPM_HOST="https://npm.linksize.com"

NPM_USER="admin@linksize.com"
NPM_PASS='Admin@#321!*.'   # özel karakterleri tek tırnak ile koru

# jq kontrolü
if ! command -v jq >/dev/null 2>&1; then
  echo "Hata: jq yüklü değil. Lütfen yükleyin (apt install jq veya apk add jq)"
  exit 1
fi

# ------------- Token alma ----------------
echo "Token alınıyor..."
TOKEN=$(curl -s -X POST "$NPM_HOST/api/tokens" \
  -H "Content-Type: application/json" \
  -d "{\"identity\":\"$NPM_USER\",\"secret\":\"$NPM_PASS\"}" | jq -r '.token')

if [ "$TOKEN" == "null" ] || [ -z "$TOKEN" ]; then
  echo "Hata: Token alınamadı. Kullanıcı adı/şifreyi veya API portunu kontrol et."
  exit 1
fi

echo "Token alındı: $TOKEN"

# ------------- Proxy host listesini çekme ----------------
echo "Host listesi alınıyor..."
curl -s -X GET "$NPM_HOST/api/nginx/proxy-hosts" \
  -H "Authorization: Bearer $TOKEN" | jq -r '.[].forward_host'

