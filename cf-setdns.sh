#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [ -f ".env" ]; then
  set -o allexport
  # shellcheck disable=SC1091
  source .env
  set +o allexport
  echo "[cf-setdns] .env yüklendi"
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "[cf-setdns] Hata: python3 bulunamadı." >&2
  exit 1
fi

if [ "$#" -gt 0 ]; then
  echo "[cf-setdns] cf-setdns.py çalıştırılıyor: $*"
else
  echo "[cf-setdns] cf-setdns.py çalıştırılıyor (DOMAIN .env veya prompt ile sağlanacak)"
fi

exec python3 ./cf-setdns.py "$@"
