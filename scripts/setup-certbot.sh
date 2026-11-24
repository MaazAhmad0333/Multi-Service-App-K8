#!/usr/bin/env bash
set -Eeuo pipefail

if (( EUID != 0 )); then
  echo "ERROR: Run this script as root (for example, with sudo)." >&2
  exit 1
fi

APP_DOMAIN="${APP_DOMAIN:-shoplite.mohsintalha.com}"
CERTBOT_EMAIL="${CERTBOT_EMAIL:?Set CERTBOT_EMAIL to an address for certificate notices.}"
AVAILABLE_KB="$(df -Pk / | awk 'NR == 2 { print $4 }')"

if (( AVAILABLE_KB < 512000 )); then
  echo "ERROR: At least 500 MiB of free space is required on / before installing Certbot; available: $((AVAILABLE_KB / 1024)) MiB." >&2
  exit 1
fi

if [[ ! "$APP_DOMAIN" =~ ^[A-Za-z0-9.-]+$ ]]; then
  echo "ERROR: APP_DOMAIN must be a hostname without a scheme or path." >&2
  exit 1
fi

SITE_CONFIG="/etc/nginx/sites-available/shoplite"
FRONTEND_WAS_RUNNING=false
SETUP_COMPLETE=false

restore_frontend_on_failure() {
  local status=$?
  if (( status != 0 )) && [[ "$FRONTEND_WAS_RUNNING" == true ]] && [[ "$SETUP_COMPLETE" != true ]]; then
    systemctl stop nginx 2>/dev/null || true
    docker start frontend >/dev/null || \
      echo "WARNING: Could not restart the previous frontend container." >&2
  fi
}
trap restore_frontend_on_failure EXIT

if ! systemctl is-active --quiet nginx; then
  if docker inspect frontend >/dev/null 2>&1; then
    FRONTEND_STATUS="$(docker inspect --format '{{.State.Running}}' frontend)"
    if [[ "$FRONTEND_STATUS" == true ]]; then
      docker stop frontend >/dev/null
      FRONTEND_WAS_RUNNING=true
    fi
  fi
fi

PACKAGES_MISSING=false
for package in nginx certbot python3-certbot-nginx; do
  if ! dpkg-query -W -f='${Status}' "$package" 2>/dev/null |
    grep -q 'install ok installed'; then
    PACKAGES_MISSING=true
  fi
done

if [[ "$PACKAGES_MISSING" == true ]]; then
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y nginx certbot python3-certbot-nginx
fi

if [[ ! -f "$SITE_CONFIG" ]]; then
  cat > "$SITE_CONFIG" <<EOF
server {
    listen 80;
    listen [::]:80;
    server_name ${APP_DOMAIN};

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF
  rm -f /etc/nginx/sites-enabled/default
  ln -s "$SITE_CONFIG" /etc/nginx/sites-enabled/shoplite
fi

DEFAULT_SITE="/etc/nginx/sites-available/shoplite-default"
cat > "$DEFAULT_SITE" <<'EOF'
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;
    return 444;
}

server {
    listen 443 ssl default_server;
    listen [::]:443 ssl default_server;
    server_name _;
    ssl_reject_handshake on;
}
EOF
ln -sfn "$DEFAULT_SITE" /etc/nginx/sites-enabled/shoplite-default

nginx -t
systemctl enable --now nginx

certbot --nginx \
  --non-interactive \
  --agree-tos \
  --redirect \
  --email "$CERTBOT_EMAIL" \
  --domain "$APP_DOMAIN"

install -d -m 755 /etc/letsencrypt/renewal-hooks/deploy
cat > /etc/letsencrypt/renewal-hooks/deploy/20-reload-shoplite-nginx <<'EOF'
#!/bin/sh
systemctl reload nginx
EOF
chmod 755 /etc/letsencrypt/renewal-hooks/deploy/20-reload-shoplite-nginx

systemctl enable --now certbot.timer
systemctl reload nginx
SETUP_COMPLETE=true

echo "Certbot is configured for $APP_DOMAIN. The frontend will be available after deployment starts it on 127.0.0.1:8080."
