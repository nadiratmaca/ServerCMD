#!/usr/bin/env bash

#############################################

# WordPress Multisite .htaccess Generator

# Author: Nadir Atmaca

# Revision: 1.0

#############################################

HTACCESS_FILE="wp/.htaccess"

echo "WordPress Multisite .htaccess düzenleyici"
echo "----------------------------------"

#############################################

# wp klasörü kontrol

#############################################

if [ ! -d "wp" ]; then
echo "wp klasörü bulunamadı!"
exit 1
fi

#############################################

# htaccess yoksa oluştur

#############################################

if [ ! -f "$HTACCESS_FILE" ]; then
echo ".htaccess dosyası yok, oluşturuluyor..."
touch "$HTACCESS_FILE"
fi

#############################################

# Multisite .htaccess yaz

#############################################

cat > "$HTACCESS_FILE" <<'EOF'
RewriteEngine On

RewriteCond %{HTTP:X-Forwarded-Proto} =https
RewriteRule .* - [E=HTTPS:on]

RewriteRule .* - [E=HTTP_AUTHORIZATION:%{HTTP:Authorization}]
RewriteBase /
RewriteRule ^index.php$ - [L]

# add a trailing slash to /wp-admin

RewriteRule ^([_0-9a-zA-Z-]+/)?wp-admin$ $1wp-admin/ [R=301,L]

RewriteCond %{REQUEST_FILENAME} -f [OR]
RewriteCond %{REQUEST_FILENAME} -d
RewriteRule ^ - [L]

RewriteRule ^([_0-9a-zA-Z-]+/)?(wp-(content|admin|includes).*) $2 [L]
RewriteRule ^([_0-9a-zA-Z-]+/)?(.*.php)$ $2 [L]
RewriteRule . index.php [L]
EOF

#############################################

# sonuç

#############################################

echo ""
echo "Multisite .htaccess güncellendi:"
echo "----------------------------------"
cat "$HTACCESS_FILE"
echo "----------------------------------"
