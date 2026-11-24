#!/usr/bin/env bash
set -Eeuo pipefail

if (( EUID != 0 )); then
  echo "ERROR: Run this script as root (for example, with sudo)." >&2
  exit 1
fi

APP_DOMAIN="${APP_DOMAIN:-shoplite.mohsintalha.com}"

if ! command -v certbot >/dev/null 2>&1; then
  echo "ERROR: Certbot is not installed. Run setup-certbot.sh first." >&2
  exit 1
fi

certbot renew --cert-name "$APP_DOMAIN" --quiet
systemctl reload nginx

echo "Certificate renewal check completed for $APP_DOMAIN."
