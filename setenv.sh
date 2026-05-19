#!/usr/bin/env bash

# ==============================================================================
# Amaç: WordPress .env Dosyasını Dinamik Olarak Oluşturmak ve Güncellemek
# Özellik: DB_PREFIX otomatik önerilir ve elle değiştirilebilir.
# Uyumluluk: Ubuntu, Debian, CentOS (Tüm Bash tabanlı sistemler)
# ==============================================================================

ENV_FILE=.env
echo "WordPress .env Oluşturucu / Güncelleyici"
echo "----------------------------------"

# Mevcut değerleri tutacak değişkenler (Varsayılanlar)
CURRENT_DOMAIN=""
CURRENT_DB_PREFIX=""
CURRENT_DB_GRP=""
CURRENT_THEMA=""
CURRENT_MULTISITE="0"
CURRENT_DEBUG="0"
CURRENT_DB_USER=""
CURRENT_DB_PASS=""

#############################################
# Mevcut .env varsa değerleri çek
#############################################
if [ -f "$ENV_FILE" ]; then
    echo ".env dosyası bulundu, değerler okunuyor..."
    CURRENT_DOMAIN=$(grep '^DOMAIN=' $ENV_FILE | cut -d '=' -f2)
    CURRENT_DB_PREFIX=$(grep '^DB_PREFIX=' $ENV_FILE | cut -d '=' -f2)
    CURRENT_THEMA=$(grep '^THEMA=' $ENV_FILE | cut -d '=' -f2)
    CURRENT_MULTISITE=$(grep '^MULTISITE=' $ENV_FILE | cut -d '=' -f2)
    CURRENT_DEBUG=$(grep '^DEBUG=' $ENV_FILE | cut -d '=' -f2)
    CURRENT_DB_USER=$(grep '^DB_USER=' $ENV_FILE | cut -d '=' -f2)
    CURRENT_DB_PASS=$(grep '^DB_PASS=' $ENV_FILE | cut -d '=' -f2)
    CURRENT_DB_GRP=$(grep '^DB=' $ENV_FILE | cut -d '=' -f2 | cut -d '_' -f1)
fi

#############################################
# Domain Belirleme
#############################################
DOMAIN_FOLDER=$(basename "$(pwd)")
if [ -n "$CURRENT_DOMAIN" ]; then
    read -p "Domain [$CURRENT_DOMAIN]: " DOMAIN
    DOMAIN=${DOMAIN:-$CURRENT_DOMAIN}
else
    DOMAIN=$1
    if [ -z "$DOMAIN" ]; then
        read -p "Domain girin (boş bırakırsanız $DOMAIN_FOLDER kullanılır): " DOMAIN
    fi
    if [ -z "$DOMAIN" ]; then
        if [[ "$DOMAIN_FOLDER" =~ \.[^.]+- ]]; then
            main_part="${DOMAIN_FOLDER%-*}"
            sub_part="${DOMAIN_FOLDER##*-}"
            DOMAIN=$sub_part.$main_part
        else
            DOMAIN=$DOMAIN_FOLDER
        fi
        echo "Domain klasör adından türetildi: $DOMAIN"
    fi
fi

#############################################
# DB_PREFIX Belirleme (Öneri + Elle Girme Seçeneği)
#############################################
if [ -n "$CURRENT_DB_PREFIX" ]; then
    # Eğer eski .env varsa mevcut olanı öner
    SUGGESTED_PREFIX=$CURRENT_DB_PREFIX
else
    # Yoksa domain ilk harfi + yyMmDd formatında otomatik üret
    FIRST_CHAR=$(echo "$DOMAIN" | cut -c1 | tr '[:upper:]' '[:lower:]')
    DATE=$(date +"%y%m%d")
    SUGGESTED_PREFIX="${FIRST_CHAR}${DATE}"
fi

read -p "DB_PREFIX [$SUGGESTED_PREFIX]: " INPUT_PREFIX
DB_PREFIX=${INPUT_PREFIX:-$SUGGESTED_PREFIX}

# Eğer kullanıcı prefix sonuna alt tire eklemediyse otomatik eklemek isterseniz (opsiyonel)
# DB_PREFIX şablonunun sonuna alt tire koymuyoruz, WordPress kurulumunda kendisi ekleyebilir 
# veya direkt yazıldığı gibi çıktıya basılır.

#############################################
# Tema Seçimi
#############################################
if [ -n "$CURRENT_THEMA" ]; then
    read -p "Tema (Avada/Enfold/Diğer) [$CURRENT_THEMA]: " THEMA
    THEMA=${THEMA:-$CURRENT_THEMA}
else
    echo ""
    echo "Tema seçin:"
    echo "1) Avada"
    echo "2) Enfold"
    echo "3) Diğer"
    read -p "Seçiminiz (1-3): " THEME_OPTION
    case $THEME_OPTION in
        1) THEMA="avada" ;;
        2) THEMA="enfold" ;;
        3) read -p "Tema adını girin: " THEMA ;;
        *) THEMA="diğer" ;;
    esac
fi

#############################################
# DB Grup Seçimi & Bilgilerin Oluşturulması
#############################################
SUGGESTED_GRP=$(basename "$(dirname "$(pwd)")")

if [ -z "$SUGGESTED_GRP" ] || [ "$SUGGESTED_GRP" = "." ] || [ "$SUGGESTED_GRP" = "/" ]; then
    SUGGESTED_GRP="db"
fi

if [ -n "$CURRENT_DB_GRP" ]; then
    SUGGESTED_GRP=$CURRENT_DB_GRP
fi

echo ""
read -p "DB Grup Adı [$SUGGESTED_GRP]: " INPUT_GRP
DB_GRP=${INPUT_GRP:-$SUGGESTED_GRP}
DB_GRP=$(echo "$DB_GRP" | tr '[:upper:]' '[:lower:]')

# DB_USER ve DB_PASS mevcut .env'de yoksa otomatik oluştur
if [ -n "$CURRENT_DB_USER" ]; then
    DB_USER=$CURRENT_DB_USER
    DB_PASS=$CURRENT_DB_PASS
    echo "Mevcut DB kimlik bilgileri korunuyor."
else
    DOMAIN_CLEAN=$(echo "$DOMAIN" | cut -d '.' -f1 | tr '[:upper:]' '[:lower:]')
    DB_USER="usr_${DB_GRP}_${DOMAIN_CLEAN}"
    
    if command -v openssl >/dev/null 2>&1; then
        DB_PASS=$(openssl rand -base64 48 | tr -dc 'a-zA-Z0-9' | head -c 64)
    else
        DB_PASS=$(tr -dc 'a-zA-Z0-9' < /dev/urandom | head -c 64)
    fi
    echo "Yeni DB Kullanıcısı ve Güçlü Şifre otomatik oluşturuldu."
fi

#############################################
# MULTISITE & DEBUG (Her zaman sor)
#############################################
echo ""
read -p "Multisite (0/1) [$CURRENT_MULTISITE]: " MULTISITE
MULTISITE=${MULTISITE:-$CURRENT_MULTISITE}

read -p "Debug (0/1) [$CURRENT_DEBUG]: " DEBUG
DEBUG=${DEBUG:-$CURRENT_DEBUG}

#############################################
# .env dosyasını YENİDEN yaz (Tırnaksız Standart)
#############################################
cat <<EOF > $ENV_FILE
DOMAIN=$DOMAIN
DB_PREFIX=$DB_PREFIX
DB=${DB_GRP}_${DOMAIN}
THEMA=$THEMA
MULTISITE=$MULTISITE
DEBUG=$DEBUG
###################################
DB_USER=$DB_USER
DB_PASS=$DB_PASS
COMPOSE_VER=2.0
EOF

echo ""
echo ".env dosyası başarıyla güncellendi/oluşturuldu:"
echo "----------------------------------"
cat $ENV_FILE
echo "----------------------------------"