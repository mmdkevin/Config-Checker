#!/usr/bin/env bash
# Config Checker installer — upstream: https://github.com/kutovoys/xray-checker
set -Eeuo pipefail
umask 077
DIR=/opt/config-checker
SITE=/etc/nginx/sites-available/config-checker
LINK=/etc/nginx/sites-enabled/config-checker
MODE=${1:---install}
[[ $EUID == 0 ]] || { echo 'Run as root.' >&2; exit 1; }
[[ -r /etc/os-release ]] || exit 1
. /etc/os-release
[[ $ID == ubuntu || $ID == debian ]] || { echo 'Ubuntu/Debian only.' >&2; exit 1; }
trap 'echo "Failed at line $LINENO. Review the error above. No success is assumed." >&2' ERR
say(){ printf '\n==> %s\n' "$*"; }
die(){ printf 'Error: %s\n' "$*" >&2; exit 1; }
ask(){ local label=$1 default=${2:-} answer; read -r -p "$label${default:+ [$default]}: " answer </dev/tty; printf '%s' "${answer:-$default}"; }
secret(){ local answer; read -r -s -p "$1: " answer </dev/tty; printf '\n' >/dev/tty; printf '%s' "$answer"; }
compose(){ env -u SUBSCRIPTION_URL -u METRICS_PASSWORD -u WEB_PUBLIC docker compose --project-directory "$DIR" -f "$DIR/compose.yml" --env-file "$DIR/.env" "$@"; }
health(){ local i; for ((i=0;i<60;i++)); do if curl -fsS --max-time 2 http://127.0.0.1:2112/health >/dev/null; then return; fi; sleep 2; done; die 'Health check failed. Run docker compose logs in /opt/config-checker (redact secrets).'; }
# Generate CSS with a quoted, escaped string; never interpolate user text into shell code.
brand(){
  local choice text
  choice=$(ask 'Footer: 1=hide, 2=custom text, 3=original' 1)
  case "$choice" in 1|3) text='' ;; 2) text=$(ask 'Footer text' 'Network Status'); [[ -n $text ]] || die 'Text required.' ;; *) die 'Invalid footer choice.' ;; esac
  python3 - "$DIR/custom/custom.css" "$choice" "$text" <<'PY'
import sys
from pathlib import Path
p, mode, text = sys.argv[1:]
selector = 'footer, .footer:not(footer *)'
if mode == '1':
    css = f'{selector} {{ display: none !important; }}\n'
elif mode == '2':
    value = '"' + ''.join('\\%x ' % ord(c) if c in '\\"<>\n\r\f' else c for c in text) + '"'
    css = f'''{selector} {{ font-size: 0 !important; }}
footer > *, .footer:not(footer *) > * {{ display: none !important; }}
footer::after, .footer:not(footer *)::after {{ content: {value}; font-size: 14px; color: var(--text-muted, #71717a); }}
'''
else:
    css = '/* Upstream footer unchanged. */\n'
Path(p).write_text(css, encoding='utf-8')
Path(p).chmod(0o644)
PY
}
check_security(){
# Public dashboards should never expose the administrative API without credentials.
metrics_code=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:2112/metrics)
if [[ $metrics_code != 401 && $metrics_code != 403 ]]; then compose stop; die "Unauthenticated metrics returned $metrics_code; stopped checker for safety."; fi
if ! ss -H -ltn 'sport = :2112' | awk '$4 !~ /^127\.0\.0\.1:2112$/ {bad=1} END{exit bad}'; then compose stop; die 'Unexpected public metrics bind; stopped checker.'; fi
}
enable_tls(){
say 'Issuing TLS certificate (requires correct DNS and inbound TCP/80)'
if ! certbot certonly --cert-name "$domain" --webroot -w /var/www/config-checker-acme --non-interactive --agree-tos --email "$email" -d "$domain"; then
  die 'TLS issuance failed. Existing site unchanged. Fix DNS/port 80, then see README recovery.'
fi
cp "$SITE" "$DIR/nginx-before-tls.conf"
cat > "$SITE" <<NGINX
server {
    listen 80;
    server_name $domain;
    location ^~ /.well-known/acme-challenge/ { root /var/www/config-checker-acme; }
    location / { return 301 https://\$host\$request_uri; }
}
server {
    listen 443 ssl;
    server_name $domain;
    ssl_certificate /etc/letsencrypt/live/$domain/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/$domain/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    location = /source { return 302 https://github.com/kutovoys/xray-checker; }
    location / {
        proxy_pass http://127.0.0.1:2112;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
NGINX
if ! nginx -t; then cp "$DIR/nginx-before-tls.conf" "$SITE"; die 'TLS Nginx configuration failed; Previous site file restored.'; fi
systemctl reload nginx
# Reload Nginx after successful certificate renewal.
install -d -m 0755 /etc/letsencrypt/renewal-hooks/deploy
HOOK=/etc/letsencrypt/renewal-hooks/deploy/config-checker-nginx
if [[ ! -e $HOOK ]]; then printf '#!/bin/sh\nnginx -t && systemctl reload nginx\n' > "$HOOK"; chmod 755 "$HOOK"; fi
if systemctl list-unit-files certbot.timer --no-legend | grep certbot.timer >/dev/null; then systemctl enable --now certbot.timer; else echo "Verify Certbot renewal scheduling on this system."; fi
curl --fail --silent --show-error --max-time 10 --resolve "$domain:443:127.0.0.1" "https://$domain/health" >/dev/null || die 'Local HTTPS health test failed; inspect Nginx.'
}
case "$MODE" in
  --update|--brand|--status|--ssl)
    [[ -f $DIR/compose.yml && -f $DIR/.env && -f $DIR/domain ]] || die 'Managed installation not found.'
    case "$MODE" in
      --update) compose pull; compose up -d; health; check_security ;;
      --brand) brand; compose restart; health ;;
      --status) compose ps; health; check_security ;;
      --ssl) domain=$(cat "$DIR/domain"); email=$(ask 'SSL email'); [[ $email =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]] || die 'Invalid email.'; [[ -f $SITE && -L $LINK ]] || die 'Nginx site missing.'; enable_tls ;;
    esac
    exit 0 ;;
  --install) ;;
  *) die 'Usage: install.sh [--install|--update|--brand|--status|--ssl]' ;;
esac
# Refuse to overwrite any existing instance or Nginx site.
[[ ! -e $DIR && ! -e $SITE && ! -L $LINK && ! -e $LINK ]] || die 'Existing installation/site found. Use management flags or inspect before migration.'
[[ ! -e /opt/xray-checker/compose.yml && ! -e /opt/xray-checker/docker-compose.yml ]] || die 'Existing manual Xray Checker detected. Do not install over it.'
domain=$(ask 'Dashboard domain (DNS must point to this VPS)')
domain=${domain,,}
[[ ${#domain} -le 253 && $domain =~ ^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]] || die 'Enter a domain only, without https:// or a path.'
sub=$(secret 'Subscription URL (hidden)')
[[ $sub =~ ^https?://[^[:space:]]+$ && $sub != *\\* && $sub != *\'* ]] || die 'Invalid subscription URL; percent-encode quotes/backslashes.'
password=$(secret 'Metrics password (blank = generate securely)')
if [[ -n $password && ( ${#password} -lt 12 || $password == *\\* || $password == *\'* ) ]]; then die 'Use at least 12 characters, without single quotes or backslashes.'; fi
email=$(ask 'Email for Let’s Encrypt')
[[ $email =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]] || die 'Invalid email.'
visibility=$(ask 'Public dashboard without login? y/n' y)
case "$visibility" in y|Y) public=true ;; n|N) public=false ;; *) die 'Answer y or n.' ;; esac
say 'Installing dependencies'
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y ca-certificates curl openssl nginx certbot python3-certbot-nginx python3 iproute2
if ! command -v docker >/dev/null || ! docker compose version >/dev/null 2>&1; then
  if command -v docker >/dev/null; then
    if ! DEBIAN_FRONTEND=noninteractive apt-get install -y docker-compose-plugin; then DEBIAN_FRONTEND=noninteractive apt-get install -y docker-compose-v2; fi
  else
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/$ID/gpg" -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  codename=${UBUNTU_CODENAME:-$VERSION_CODENAME}
  printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/%s %s stable\n' "$(dpkg --print-architecture)" "$ID" "$codename" > /etc/apt/sources.list.d/config-checker-docker.list
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  fi
fi
docker compose version >/dev/null
systemctl enable --now docker
systemctl enable --now nginx
if ss -H -ltn 'sport = :2112' | grep -q .; then die 'Port 2112 already in use.'; fi
if docker container inspect xray-checker >/dev/null 2>&1 || docker container inspect config-checker >/dev/null 2>&1; then die 'An existing checker container was found.'; fi
nginx_config=$(nginx -T 2>&1) || die "Existing Nginx config invalid: run nginx -t."
if awk -v d="$domain" '$1=="server_name" {for(i=2;i<=NF;i++){v=$i; sub(/;$/, "", v); if(v==d) found=1}} END{exit !found}' <<< "$nginx_config"; then die 'Domain already exists in Nginx.'; fi
if [[ -z $password ]]; then password=$(openssl rand -hex 24); generated=true; else generated=false; fi
install -d -m 0700 "$DIR"
install -d -m 0755 "$DIR/custom"
# Compose single-quoted env syntax preserves $, # and whitespace; escape backslash and quote.
quote_env(){ local s=$1; s=${s//\\/\\\\}; s=${s//\'/\\\'}; printf "'%s'" "$s"; }
{
  printf 'SUBSCRIPTION_URL=%s\n' "$(quote_env "$sub")"
  printf 'METRICS_PASSWORD=%s\n' "$(quote_env "$password")"
  printf 'WEB_PUBLIC=%s\n' "$public"
} > "$DIR/.env"
chmod 600 "$DIR/.env"
printf '%s\n' "$domain" > "$DIR/domain"
brand
cat > "$DIR/compose.yml" <<'YAML'
services:
  xray-checker:
    image: kutovoys/xray-checker:latest
    container_name: config-checker
    restart: unless-stopped
    network_mode: host
    volumes:
      - ./custom:/app/custom:ro
    environment:
      SUBSCRIPTION_URL: "${SUBSCRIPTION_URL:?missing subscription}"
      SUBSCRIPTION_UPDATE: "true"
      SUBSCRIPTION_UPDATE_INTERVAL: "300"
      PROXY_CHECK_METHOD: "status"
      PROXY_STATUS_CHECK_URL: "http://cp.cloudflare.com/generate_204"
      PROXY_CHECK_INTERVAL: "60"
      PROXY_TIMEOUT: "10"
      SIMULATE_LATENCY: "true"
      WEB_PUBLIC: "${WEB_PUBLIC:-true}"
      WEB_SHOW_DETAILS: "false"
      WEB_CUSTOM_ASSETS_PATH: "/app/custom"
      METRICS_HOST: "127.0.0.1"
      METRICS_PORT: "2112"
      METRICS_PROTECTED: "true"
      METRICS_USERNAME: "admin"
      METRICS_PASSWORD: "${METRICS_PASSWORD:?missing password}"
      LOG_LEVEL: "info"
      XRAY_LOG_LEVEL: "none"
YAML
say 'Starting checker'
compose config --quiet
compose pull
compose up -d
health
check_security
say 'Configuring Nginx' 
# Add hash setting only if no active setting exists; avoid duplicate directives.
if ! grep -E '^[[:space:]]*server_names_hash_bucket_size[[:space:]]' <<< "$nginx_config" >/dev/null; then
  HASH=/etc/nginx/conf.d/00-config-checker-hash.conf
  [[ ! -e $HASH ]] || die 'Hash configuration file already exists.'
  printf 'server_names_hash_bucket_size 128;\n' > "$HASH"
  if ! nginx -t; then rm -f "$HASH"; die 'Nginx hash configuration failed.'; fi
fi
# HTTP initially permits ACME only; dashboard is not exposed until TLS is issued.
install -d -m 0755 /var/www/config-checker-acme
cat > "$SITE" <<NGINX
server {
    listen 80;
    server_name $domain;
    location ^~ /.well-known/acme-challenge/ { root /var/www/config-checker-acme; }
    location / { return 404; }
}
NGINX
ln -s "$SITE" "$LINK"
if ! nginx -t; then rm -f "$LINK"; die 'Nginx configuration failed; existing running config left untouched.'; fi
systemctl reload nginx
enable_tls
say 'Installation complete'
printf 'Dashboard: https://%s\nMetrics user: admin\nCredentials: %s/.env (root only)\nSource: https://%s/source\n' "$domain" "$DIR" "$domain"
if [[ $generated == true ]]; then printf 'Generated password stored in .env; not printed to terminal.\n'; fi
