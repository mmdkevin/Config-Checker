#!/usr/bin/env bash
# Config Checker installer — upstream: https://github.com/kutovoys/xray-checker
set -Eeuo pipefail
umask 077
DIR=/opt/config-checker
SITE=/etc/nginx/sites-available/config-checker
LINK=/etc/nginx/sites-enabled/config-checker
[[ $EUID == 0 ]] || { echo 'Run as root.' >&2; exit 1; }
[[ -r /etc/os-release ]] || exit 1
. /etc/os-release
[[ $ID == ubuntu || $ID == debian ]] || { echo 'Ubuntu/Debian only.' >&2; exit 1; }
trap 'echo "Failed at line $LINENO. Review the error above. No success is assumed." >&2' ERR
say(){ printf '\n==> %s\n' "$*"; }
die(){ printf 'Error: %s\n' "$*" >&2; exit 1; }
ask(){ local label=$1 default=${2:-} answer; read -r -p "$label${default:+ [$default]}: " answer </dev/tty || exit 1; printf '%s' "${answer:-$default}"; }
secret(){ local answer; read -r -s -p "$1: " answer </dev/tty || exit 1; printf '\n' >/dev/tty; printf '%s' "$answer"; }
compose(){ env -u SUBSCRIPTION_URL -u METRICS_PASSWORD -u WEB_PUBLIC -u METRICS_USERNAME -u PROXY_CHECK_METHOD -u PROXY_CHECK_INTERVAL -u PROXY_TIMEOUT -u PROXY_STATUS_CHECK_URL -u PROXY_IP_CHECK_URL -u PROXY_DOWNLOAD_URL -u PROXY_DOWNLOAD_TIMEOUT -u SUBSCRIPTION_UPDATE_INTERVAL -u LOG_LEVEL -u XRAY_LOG_LEVEL docker compose --project-directory "$DIR" -f "$DIR/compose.yml" --env-file "$DIR/.env" "$@"; }
health(){ local i; for ((i=0;i<60;i++)); do if curl -fsS --max-time 2 http://127.0.0.1:2112/health >/dev/null; then return; fi; sleep 2; done; echo 'Health check failed. Run docker compose logs in /opt/config-checker (redact secrets).' >&2; return 1; }
# Config-Checker v2.0 — manager, upstream engine remains unchanged.
VERSION=2.0.0
SELF=${BASH_SOURCE[0]}
LOCAL=/usr/local/bin/config-checker
RAW=https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh
# Process substitution is not a seekable file. Re-fetch into a private file for the local command.
if [[ $SELF == /dev/fd/* || $SELF == /proc/*/fd/* ]]; then
  temp=$(mktemp /tmp/config-checker.XXXXXXXX)
  trap 'rm -f "$temp"' EXIT
  curl -fsSL "$RAW" -o "$temp"
  bash -n "$temp"
  bash "$temp" "$@"
  exit $?
fi
local_command(){
  if [[ -L $LOCAL || ( -e $LOCAL && ! -f $LOCAL ) ]]; then die 'Local command path is not a regular file.'; fi
  if [[ -f $LOCAL ]] && ! grep -Fq 'Config-Checker v2.0 — manager' "$LOCAL"; then die 'Local command already belongs to another program.'; fi
  if [[ ! $SELF -ef $LOCAL ]]; then install -m 0755 "$SELF" "$LOCAL"; fi
}
installed(){ [[ ! -L $DIR && -f $DIR/compose.yml && -f $DIR/.env && -f $DIR/domain ]]; }
need_install(){ installed || { echo 'Install Config-Checker first.'; return 1; }; }
confirm(){ [[ $(ask "$1 (y/N)" n) =~ ^[yY]$ ]]; }
wait_key(){ read -r -p 'Press Enter to continue...' _ </dev/tty || true; }
valid_domain(){ [[ ${#1} -le 253 && $1 =~ ^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]]; }
valid_url(){ [[ $1 =~ ^https?://[^[:space:]]+$ && $1 != *\\* && $1 != *\'* ]]; }
valid_email(){ [[ $1 =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]]; }
valid_num(){ [[ $1 =~ ^[1-9][0-9]{0,5}$ ]] && (( 10#$1 <= 86400 )); }
valid_password(){ [[ ${#1} -ge 12 && $1 != *\\* && $1 != *\'* && $1 != *$'\r'* ]]; }
quote_env(){ printf "'%s'" "$1"; }
# Never source .env: it is data, not shell code. Values are passed over stdin, not command arguments.
env_set(){ printf '%s' "$2" | python3 -c 'import sys,pathlib,re; p=pathlib.Path(sys.argv[1]); k=sys.argv[2]; v=sys.stdin.read(); lines=p.read_text().splitlines(); lines=[l for l in lines if not re.match(r"^\s*"+re.escape(k)+r"\s*=",l)]; p.write_text("\n".join(lines+[k+"="+chr(39)+v+chr(39)])+"\n"); p.chmod(0o600)' "$DIR/.env" "$1"; }
env_get(){ python3 - "$DIR/.env" "$1" "${2:-}" <<'PY'
import sys,re,pathlib
p,k,d=sys.argv[1:]; v=d
for l in pathlib.Path(p).read_text().splitlines():
 m=re.match(r'^\s*'+re.escape(k)+r'\s*=\s*(.*)$',l)
 if m:
  v=m[1].strip()
  if len(v)>1 and v[0]==v[-1] and v[0] in "\"'": v=v[1:-1]
print(v,end='')
PY
}
network_current(){ if grep -Eq '^[[:space:]]*network_mode: host' "$DIR/compose.yml"; then echo host; else echo bridge; fi; }
write_compose(){
 local mode=$1 image=${2:-kutovoys/xray-checker:latest}
 [[ $image =~ ^kutovoys/xray-checker(:[a-zA-Z0-9_.-]+|@sha256:[a-f0-9]{64})?$ ]] || die 'Unsupported image in existing installation.'
 cat > "$DIR/compose.yml" <<YAML
services:
  xray-checker:
    image: $image
    container_name: config-checker
    restart: unless-stopped
YAML
 if [[ $mode == host ]]; then
   printf '    network_mode: host\n' >> "$DIR/compose.yml"
 else
   printf '    ports:\n      - "127.0.0.1:2112:2112"\n' >> "$DIR/compose.yml"
 fi
 cat >> "$DIR/compose.yml" <<'YAML'
    volumes:
      - ./custom:/app/custom:ro
    environment:
      SUBSCRIPTION_URL: "${SUBSCRIPTION_URL:?missing subscription}"
      SUBSCRIPTION_UPDATE: "true"
      SUBSCRIPTION_UPDATE_INTERVAL: "${SUBSCRIPTION_UPDATE_INTERVAL:-300}"
      PROXY_CHECK_METHOD: "${PROXY_CHECK_METHOD:-status}"
      PROXY_STATUS_CHECK_URL: "${PROXY_STATUS_CHECK_URL:-http://cp.cloudflare.com/generate_204}"
      PROXY_IP_CHECK_URL: "${PROXY_IP_CHECK_URL:-https://api.ipify.org?format=text}"
      PROXY_DOWNLOAD_URL: "${PROXY_DOWNLOAD_URL:-https://proof.ovh.net/files/1Mb.dat}"
      PROXY_DOWNLOAD_TIMEOUT: "${PROXY_DOWNLOAD_TIMEOUT:-60}"
      PROXY_CHECK_INTERVAL: "${PROXY_CHECK_INTERVAL:-60}"
      PROXY_TIMEOUT: "${PROXY_TIMEOUT:-10}"
      SIMULATE_LATENCY: "true"
      WEB_PUBLIC: "${WEB_PUBLIC:-true}"
      WEB_SHOW_DETAILS: "false"
      WEB_CUSTOM_ASSETS_PATH: "/app/custom"
      METRICS_PORT: "2112"
      METRICS_PROTECTED: "true"
      METRICS_USERNAME: "${METRICS_USERNAME:-admin}"
      METRICS_PASSWORD: "${METRICS_PASSWORD:?missing password}"
      LOG_LEVEL: "${LOG_LEVEL:-info}"
      XRAY_LOG_LEVEL: "${XRAY_LOG_LEVEL:-none}"
YAML
 if [[ $mode == host ]]; then printf '      METRICS_HOST: "127.0.0.1"\n' >> "$DIR/compose.yml"; else printf '      METRICS_HOST: "0.0.0.0"\n' >> "$DIR/compose.yml"; fi
 chmod 600 "$DIR/compose.yml"
}
image_current(){ awk '$1=="image:" {print $2; exit}' "$DIR/compose.yml"; }
write_template(){
 cat > "$DIR/custom/index.html" <<'CC_TEMPLATE'
<!doctype html>
<html lang="en" dir="ltr">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{{if .SubscriptionName}}{{.SubscriptionName}}{{else}}Server Status{{end}}</title>
<link id="favicon" rel="icon" href="/favicon.ico">
<style>
:root{color-scheme:dark;--bg:#101114;--panel:#1b1d21;--line:#30333a;--text:#e9eaed;--muted:#a1a7b3;--green:#15d994;--red:#f87171;--accent:#5cc8ff}html[data-theme=light]{color-scheme:light;--bg:#f4f6fa;--panel:#fff;--line:#dce1ea;--text:#202735;--muted:#596477;--green:#087c54;--red:#b91c1c;--accent:#075eaa}*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.6 system-ui,Tahoma,sans-serif}main{max-width:1180px;margin:auto;padding:28px 20px}header,.toolbar,.node,.controls{display:flex;align-items:center;gap:12px;flex-wrap:wrap}header{justify-content:space-between;margin-bottom:24px}h1{font-size:clamp(22px,4vw,32px);margin:0;overflow-wrap:anywhere}button,input,a.control{font:inherit;color:var(--text);background:var(--panel);border:1px solid var(--line);border-radius:8px;padding:8px 12px}button{cursor:pointer}button:focus-visible,input:focus-visible{outline:2px solid var(--accent)}.summary{display:grid;grid-template-columns:repeat(auto-fit,minmax(120px,1fr));gap:12px;margin-bottom:20px}.stat,.node{background:var(--panel);border:1px solid var(--line);border-radius:12px;padding:16px}.stat strong{display:block;font-size:26px}.muted{color:var(--muted)}.good{color:var(--green)}.bad{color:var(--red)}.toolbar{justify-content:space-between;margin-bottom:16px}input{min-width:0;max-width:100%;width:300px}#nodes{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%,290px),1fr));gap:12px}.node{justify-content:space-between;align-items:flex-start}.node-name{min-width:0;flex:1;overflow-wrap:anywhere}.dot{display:inline-block;width:9px;height:9px;border-radius:100%;background:currentColor;margin-inline-end:7px}.latency{font-weight:650;white-space:nowrap;direction:ltr;unicode-bidi:isolate}#cc-footer{text-align:center;border-top:1px solid var(--line);margin-top:32px;padding:20px;color:var(--muted)}#logo{max-height:42px;max-width:160px;object-fit:contain}a{color:var(--accent)}[hidden]{display:none!important}.statusline{margin:20px 0 0}.technical{font-size:12px;overflow-wrap:anywhere}html[dir=rtl] body{font-family:Tahoma,system-ui,sans-serif}
</style>
<script src="/static/cc-brand.js" defer></script>
</head>
<body><main>
<header><div class="controls"><img id="logo" alt="" hidden><h1 id="brand-title" data-fallback="{{.SubscriptionName}}">{{if .SubscriptionName}}{{.SubscriptionName}}{{else}}Server Status{{end}}</h1></div><div class="controls"><button id="language" type="button" aria-label="Change language">FA</button><button id="theme" type="button" data-i18n="theme">Theme</button></div></header>
<section class="summary" aria-label="Summary"><div class="stat"><span class="muted" data-i18n="total">Total</span><strong id="total">0</strong></div><div class="stat"><span class="good" data-i18n="online">Online</span><strong id="online" class="good">0</strong></div><div class="stat"><span class="bad" data-i18n="offline">Offline</span><strong id="offline" class="bad">0</strong></div></section>
<div class="toolbar"><input id="search" type="search" placeholder="Search servers" aria-label="Search servers"><button id="refresh" type="button" data-i18n="refresh">Refresh</button></div>
<div id="nodes">
{{range .Endpoints}}<article class="node" data-online="{{if .Status}}1{{else}}0{{end}}"><div class="node-name"><div><bdi>{{.Name}}</bdi></div><div class="{{if .Status}}good{{else}}bad{{end}}"><span class="dot"></span><span data-i18n="{{if .Status}}online{{else}}offline{{end}}">{{if .Status}}Online{{else}}Offline{{end}}</span></div>{{if $.ShowServerDetails}}<div class="muted technical" dir="ltr">{{.ServerInfo}}</div>{{end}}{{if not $.IsPublic}}<a class="technical" href="{{.URL}}" data-i18n="details">Details</a>{{end}}</div><span class="latency {{if .Status}}good{{else}}muted{{end}}">{{if .Status}}{{formatLatency .Latency}}{{else}}—{{end}}</span></article>{{end}}
</div><p id="empty" class="muted" data-i18n="empty" hidden>No matching servers</p><p class="muted statusline" id="status" role="status" data-i18n="auto">Auto-refresh every 30 seconds</p>
<div id="cc-footer">Powered by Xray Checker</div>
</main>
<script>
window.addEventListener('DOMContentLoaded',()=>{
const $=id=>document.getElementById(id); const root=document.documentElement;
const words={en:{total:'Total',online:'Online',offline:'Offline',theme:'Theme',refresh:'Refresh',search:'Search servers',empty:'No matching servers',auto:'Auto-refresh every 30 seconds',failed:'Refresh failed; showing last available results',details:'Details',title:'Server Status'},fa:{total:'تعداد کل',online:'آنلاین',offline:'آفلاین',theme:'تغییر پوسته',refresh:'بروزرسانی',search:'جستجوی سرورها',empty:'سروری پیدا نشد',auto:'بروزرسانی خودکار هر ۳۰ ثانیه',failed:'بروزرسانی ناموفق؛ آخرین وضعیت نمایش داده شده است',details:'جزئیات',title:'وضعیت سرورها'}};
const load=(k,d)=>{try{return localStorage.getItem(k)||d}catch{return d}};const save=(k,v)=>{try{localStorage.setItem(k,v)}catch{}};
const brand=window.CC_BRAND||{};let lang=load('cc-language','en')==='fa'?'fa':'en';let theme=load('cc-theme',brand.theme||'dark');let busy=false;
function apply(){const w=words[lang];root.lang=lang;root.dir=lang==='fa'?'rtl':'ltr';root.dataset.theme=theme==='light'?'light':'dark';document.querySelectorAll('[data-i18n]').forEach(n=>{if(w[n.dataset.i18n])n.textContent=w[n.dataset.i18n]});$('language').textContent=lang==='fa'?'EN':'FA';$('search').placeholder=w.search;$('search').setAttribute('aria-label',w.search);$('brand-title').textContent=brand.title||$('brand-title').dataset.fallback||w.title;document.title=$('brand-title').textContent;const footer=$('cc-footer');footer.hidden=brand.footerMode==='hide';footer.textContent=brand.footerMode==='custom'?brand.footerText:(lang==='fa'?'ساخته‌شده با Xray Checker':'Powered by Xray Checker');if(brand.logo){$('logo').src='/static/cc-logo.png';$('logo').hidden=false}if(brand.favicon)$('favicon').href='/static/cc-favicon.ico';}
function filter(){let count=0,on=0,visible=0;const q=$('search').value.toLocaleLowerCase();document.querySelectorAll('#nodes .node').forEach(n=>{count++;if(n.dataset.online==='1')on++;n.hidden=!n.querySelector('.node-name bdi').textContent.toLocaleLowerCase().includes(q);if(!n.hidden)visible++});$('total').textContent=count;$('online').textContent=on;$('offline').textContent=count-on;$('empty').hidden=visible!==0;}
async function refresh(){if(busy)return;busy=true;try{const r=await fetch(location.href,{cache:'no-store',credentials:'same-origin'});if(!r.ok)throw Error('HTTP '+r.status);const doc=new DOMParser().parseFromString(await r.text(),'text/html');const nodes=doc.getElementById('nodes');if(!nodes)throw Error('No status data');$('nodes').replaceChildren(...Array.from(nodes.children).map(n=>document.importNode(n,true)));$('status').dataset.i18n='auto';apply();filter()}catch{$('status').dataset.i18n='failed';apply()}finally{busy=false}}
$('language').onclick=()=>{lang=lang==='en'?'fa':'en';save('cc-language',lang);apply()};$('theme').onclick=()=>{theme=theme==='light'?'dark':'light';save('cc-theme',theme);apply()};$('search').oninput=filter;$('refresh').onclick=refresh;apply();filter();setInterval(refresh,30000);
});
</script></body></html>
CC_TEMPLATE
 chmod 644 "$DIR/custom/index.html"
}
# The small settings file contains only public branding, never credentials.
brand_set(){ printf '%s' "$2" | python3 -c 'import json,sys,pathlib; p=pathlib.Path(sys.argv[1]); d=json.loads(p.read_text()) if p.exists() else {}; k=sys.argv[2]; v=sys.stdin.read(); d[k]=v; p.write_text(json.dumps(d,ensure_ascii=True)); j=p.parent/"custom/cc-brand.js"; j.write_text("window.CC_BRAND = "+json.dumps(d,ensure_ascii=True)+";\n"); j.chmod(0o644)' "$DIR/branding.json" "$1"; }
brand_get(){ python3 -c 'import json,sys,pathlib; p=pathlib.Path(sys.argv[1]); print((json.loads(p.read_text()).get(sys.argv[2],sys.argv[3]) if p.exists() else sys.argv[3]),end="")' "$DIR/branding.json" "$1" "${2:-}"; }
brand(){
 local choice val
 choice=$(ask 'Footer: 1=hide, 2=custom text, 3=original' 1)
 case $choice in
 1) brand_set footerMode hide;;
 2) val=$(ask 'Footer text' 'Network Status'); brand_set footerText "$val"; brand_set footerMode custom;;
 3) brand_set footerMode original;;
 *) die 'Invalid footer choice.';; esac
}
reset_brand(){ rm -f "$DIR/branding.json" "$DIR/custom/cc-brand.js" "$DIR/custom/cc-logo.png" "$DIR/custom/cc-favicon.ico"; brand_set footerMode original; }
# Backup managed files, and restore automatically on a failed health/security check.
apply_change(){
 local backup rc=0 pid
 backup=$(mktemp -d /var/tmp/cc-change.XXXXXXXX)
 cp -a "$DIR/.env" "$DIR/compose.yml" "$DIR/custom" "$backup/"
 [[ ! -f $DIR/branding.json ]] || cp -a "$DIR/branding.json" "$backup/"
 ( set -Eeuo pipefail; "$@"; compose config --quiet; compose up -d --force-recreate --pull never; health; check_security ) &
 pid=$!
 if wait "$pid"; then
   rm -rf -- "$backup"; say 'Settings saved.'; return 0
 else rc=$?; fi
 echo 'Change failed. Restoring previous configuration.' >&2
 cp -a "$backup/.env" "$backup/compose.yml" "$DIR/"
 rm -rf "$DIR/custom"; cp -a "$backup/custom" "$DIR/custom"
 if [[ -f $backup/branding.json ]]; then cp -a "$backup/branding.json" "$DIR/"; else rm -f "$DIR/branding.json"; fi
 if compose up -d --force-recreate --pull never && health && check_security; then rm -rf -- "$backup"; else echo "Rollback needs attention. Backup: $backup" >&2; fi
 return "$rc"
}
# Migration from the original installer: preserve its .env, domain, certificates and image.
migrate_files(){
 local oldcss=$DIR/custom/custom.css oldimage mode
 oldimage=$(image_current); mode=$(network_current)
 [[ ! -e $DIR/custom/index.html ]] || die 'An unmanaged custom template exists; back it up/remove it before migration.'
 if [[ -f $oldcss ]]; then
  python3 - "$oldcss" "$DIR/branding.json" <<'PY'
import sys,pathlib,re,json
css=pathlib.Path(sys.argv[1]).read_text(); d={'footerMode':'original'}
m=re.search(r'content:\s*"((?:\\.|[^"\\])*)"',css)
if m:
 d={'footerMode':'custom','footerText':re.sub(r'\\([0-9a-fA-F]{1,6})\s?',lambda m:chr(int(m[1],16)),m[1])}
elif re.search(r'display:\s*none\s*!important',css): d={'footerMode':'hide'}
pathlib.Path(sys.argv[2]).write_text(json.dumps(d))
PY
  brand_set theme dark
 else brand_set footerMode original; fi
 # Carry over supported literal v1 settings; leave existing .env values intact.
 local k v
 for k in METRICS_USERNAME PROXY_CHECK_METHOD PROXY_CHECK_INTERVAL PROXY_TIMEOUT PROXY_STATUS_CHECK_URL PROXY_IP_CHECK_URL PROXY_DOWNLOAD_URL PROXY_DOWNLOAD_TIMEOUT SUBSCRIPTION_UPDATE_INTERVAL LOG_LEVEL XRAY_LOG_LEVEL; do
   v=$(awk -v k="$k:" '$1==k { $1=""; sub(/^[[:space:]]+/, ""); print; exit }' "$DIR/compose.yml")
   if [[ $v == \"*\" ]]; then v=${v:1:${#v}-2}; fi
   if [[ -n $v && $v != *'${'* && $v != *\\* && $v != *\'* && -z $(env_get "$k" '') ]]; then env_set "$k" "$v"; fi
 done
 write_template
 write_compose "$mode" "$oldimage"
}
ensure_v2(){
 [[ -f $DIR/.manager-v2 ]] && return 0
 confirm 'Existing v1 installation detected. Enable v2 management and bilingual dashboard while keeping subscription, credentials and SSL?' || return 1
 local backup
 backup=$(mktemp -d /var/tmp/cc-v1-backup.XXXXXXXX)
 cp -a "$DIR/.env" "$DIR/compose.yml" "$DIR/custom" "$DIR/domain" "$backup/"
 [[ ! -f $SITE ]] || cp -a "$SITE" "$backup/nginx.conf"
 say "Private v1 backup: $backup"
 apply_change migrate_files
 printf '%s\n' "$backup" > "$DIR/migration-backup"
 touch "$DIR/.manager-v2"
 local_command
}

check_security(){
# Public dashboards should never expose the administrative API without credentials.
local metrics_code
metrics_code=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:2112/metrics) || return 1
if [[ $metrics_code != 401 && $metrics_code != 403 ]]; then compose stop; echo "Unauthenticated metrics returned $metrics_code; stopped checker for safety." >&2; return 1; fi
if ! ss -H -ltn 'sport = :2112' | awk '$4 !~ /^127\.0\.0\.1:2112$/ {bad=1} END{exit bad}'; then compose stop; echo 'Unexpected public metrics bind; stopped checker.' >&2; return 1; fi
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
        add_header Cache-Control "no-store" always;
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

install_service(){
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
DEBIAN_FRONTEND=noninteractive apt-get install -y ca-certificates curl openssl nginx certbot python3-certbot-nginx python3 iproute2 util-linux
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
{
  printf 'SUBSCRIPTION_URL=%s\n' "$(quote_env "$sub")"
  printf 'METRICS_PASSWORD=%s\n' "$(quote_env "$password")"
  printf 'WEB_PUBLIC=%s\n' "$public"
} > "$DIR/.env"
chmod 600 "$DIR/.env"
printf '%s\n' "$domain" > "$DIR/domain"
printf '%s\n' "$email" > "$DIR/email"
brand
write_template
write_compose host
touch "$DIR/.manager-v2"
local_command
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

}
set_subscription(){ local val; val=$(secret 'New subscription URL (hidden)'); valid_url "$val" || die 'Invalid URL.'; apply_change env_set SUBSCRIPTION_URL "$val"; }
set_password(){ local val; val=$(secret 'New password (blank = generate securely)'); [[ -n $val ]] || val=$(openssl rand -hex 24); valid_password "$val" || die 'At least 12 characters; no quote or backslash.'; apply_change env_set METRICS_PASSWORD "$val"; say "Credentials stored in $DIR/.env (root only)."; }
set_username(){ local val; val=$(ask 'New username' "$(env_get METRICS_USERNAME admin)"); [[ $val =~ ^[a-zA-Z0-9_.-]{1,64}$ ]] || die 'Invalid username.'; apply_change env_set METRICS_USERNAME "$val"; }
set_public(){ local val; val=$(ask 'Public dashboard without login? y/n' y); case $val in y|Y) val=true;; n|N) val=false;; *) die 'Answer y or n.';; esac; apply_change env_set WEB_PUBLIC "$val"; }
set_number(){ local val; val=$(ask "$2 (seconds)" "$(env_get "$1" "$3")"); valid_num "$val" || die 'Enter a number between 1 and 86400.'; apply_change env_set "$1" "$val"; }
set_url(){ local val; val=$(ask "$2" "$(env_get "$1" "$3")"); valid_url "$val" || die 'Invalid URL.'; apply_change env_set "$1" "$val"; }
set_method(){ local val; val=$(ask 'Check method (status/ip/download)' "$(env_get PROXY_CHECK_METHOD status)"); [[ $val == status || $val == ip || $val == download ]] || die 'Invalid check method.'; apply_change env_set PROXY_CHECK_METHOD "$val"; }
set_network(){ local val image; val=$(ask 'Network mode (host/bridge)' "$(network_current)"); [[ $val == host || $val == bridge ]] || die 'Invalid network mode.'; image=$(image_current); apply_change write_compose "$val" "$image"; }
set_debug(){ local val; val=$(ask 'Enable debug logs? y/n' n); case $val in y|Y) apply_change set_debug_values debug debug;; n|N) apply_change set_debug_values info none;; *) die 'Answer y or n.';; esac; }
set_debug_values(){ env_set LOG_LEVEL "$1"; env_set XRAY_LOG_LEVEL "$2"; }
set_title(){ local val; val=$(ask 'Dashboard title (type - to use subscription name)' "$(brand_get title -)"); [[ $val != - ]] || val=''; brand_set title "$val"; }
set_theme(){ local val; val=$(ask 'Default theme (dark/light)' "$(brand_get theme dark)"); [[ $val == dark || $val == light ]] || die 'Invalid theme.'; brand_set theme "$val"; say 'Default applies to browsers without a saved theme.'; }
set_asset(){ local kind=$1 val target; if [[ $kind == logo ]]; then target=cc-logo.png; else target=cc-favicon.ico; fi
 val=$(ask "Local path to $target (type - to remove)"); if [[ $val == - ]]; then rm -f "$DIR/custom/$target"; brand_set "$kind" ''; return; fi
 [[ -f $val && ! -L $val ]] || die 'File not found or symlink.'
 python3 - "$val" "$kind" <<'PY'
import sys,pathlib
p=pathlib.Path(sys.argv[1]); k=sys.argv[2]; b=p.read_bytes() if p.stat().st_size<=2*1024*1024 else b''
if not (b.startswith(b'\x89PNG\r\n\x1a\n') if k=='logo' else b.startswith(b'\x00\x00\x01\x00')): raise SystemExit('Expected PNG logo / ICO favicon, max 2 MiB.')
PY
 install -m 0644 "$val" "$DIR/custom/$target"; brand_set "$kind" yes
}
ssl_email(){ local e; e=$(ask 'Email for Let’s Encrypt' "$(cat "$DIR/email" 2>/dev/null || true)"); valid_email "$e" || die 'Invalid email.'; printf '%s\n' "$e" > "$DIR/email"; }
http_site(){ cat > "$SITE" <<NGINX
server {
    listen 80;
    server_name $domain;
    location ^~ /.well-known/acme-challenge/ { root /var/www/config-checker-acme; }
    location / { return 404; }
}
NGINX
}
ssl_retry(){ [[ -f $SITE && -L $LINK ]] || die "Nginx site missing. Inspect partial installation before retrying."; domain=$(cat "$DIR/domain"); ssl_email; email=$(cat "$DIR/email"); enable_tls; }
ssl_renew(){ domain=$(cat "$DIR/domain"); certbot renew --cert-name "$domain"; nginx -t && systemctl reload nginx; }
ssl_info(){ domain=$(cat "$DIR/domain"); if [[ -r /etc/letsencrypt/live/$domain/fullchain.pem ]]; then openssl x509 -in "/etc/letsencrypt/live/$domain/fullchain.pem" -noout -subject -issuer -dates; else echo 'Certificate not found.'; fi; }
change_domain(){
 local old new save rc=0 config
 old=$(cat "$DIR/domain"); new=$(ask 'New domain (DNS must already point here)' "$old"); new=${new,,}; valid_domain "$new" || die 'Invalid domain.'; [[ $new != "$old" ]] || { echo 'No change.'; return; }
 config=$(nginx -T 2>&1) || die 'Existing Nginx config invalid.'
 if awk -v d="$new" '$1=="server_name" {for(i=2;i<=NF;i++){v=$i; sub(/;$/, "", v); if(v==d) found=1}} END{exit !found}' <<< "$config"; then die 'Domain already exists in Nginx.'; fi
 ssl_email; email=$(cat "$DIR/email"); confirm 'Temporarily switch dashboard to new domain for certificate issuance?' || return 0
 save=$(mktemp /var/tmp/cc-nginx.XXXXXXXX); cp "$SITE" "$save"; domain=$new
 set +e
 ( set -e; http_site; nginx -t; systemctl reload nginx; enable_tls )
 rc=$?
 set -e
 if ((rc)); then cp "$save" "$SITE"; nginx -t && systemctl reload nginx; rm -f "$save"; die 'Domain change failed; restored previous site.'; fi
 printf '%s\n' "$new" > "$DIR/domain"; rm -f "$save"; say "New dashboard: https://$new"; say "Old SSL certificate ($old) retained; remove it manually if unused."
}
uninstall_service(){
 need_install || return 1
 local domain backup; domain=$(cat "$DIR/domain"); valid_domain "$domain" || die 'Invalid stored domain.'
 confirm "Permanently remove Config-Checker, its subscription and site ($domain)?" || return 0
 # Remove only this managed site; never remove shared packages or unrelated certificates.
 compose down --volumes --remove-orphans
 if [[ -L $LINK && $(readlink -f "$LINK") == "$SITE" ]]; then rm -f "$LINK"; fi
 if ! nginx -t; then [[ ! -f $SITE ]] || ln -sfn "$SITE" "$LINK"; die 'Nginx validation failed; site link restored.'; fi
 systemctl reload nginx; rm -f "$SITE"
 if [[ -f /etc/letsencrypt/renewal/$domain.conf ]]; then
   if confirm "Delete SSL certificate $domain (only if no other service uses it)?"; then certbot delete --cert-name "$domain" --non-interactive; fi
 fi
 if confirm 'Remove the upstream Docker image if unused by other containers?'; then docker image rm "$(image_current)" || echo 'Image retained (in use or already removed).'; fi
 if [[ -f $DIR/migration-backup ]]; then
   backup=$(cat "$DIR/migration-backup")
   if [[ $backup =~ ^/var/tmp/cc-v1-backup\.[a-zA-Z0-9]+$ && -d $backup && ! -L $backup && -O $backup ]]; then
     if confirm "Delete private v1 migration backup ($backup), including its credentials?"; then rm -rf -- "$backup"; else say "Private backup retained: $backup"; fi
   fi
 fi
 rm -rf -- "$DIR"
 if [[ -f $LOCAL ]] && grep -Fq 'Config-Checker v2.0 — manager' "$LOCAL"; then rm -f "$LOCAL"; fi
 say 'Config-Checker removed. Shared Docker/Nginx/Certbot, DNS, shared hash setting, and any backups not selected for deletion were preserved.'
}
status_service(){ compose ps; printf 'Domain: https://%s\nNetwork: %s\n' "$(cat "$DIR/domain")" "$(network_current)"; curl -fsS --max-time 5 http://127.0.0.1:2112/health; printf '\n'; }
restart_service(){ compose restart; health; check_security; }
# Run operations in a separate shell so a failed command returns to the menu.
run_action(){ local rc; set +e; ( set -Eeuo pipefail; "$@" ); rc=$?; set -e; ((rc==0)) || printf '\nOperation failed (exit %s).\n' "$rc" >&2; wait_key; }
header(){ [[ ! -t 1 || ${TERM:-dumb} == dumb ]] || clear; printf '\n========================================\n  CONFIG-CHECKER  v%s\n  %s\n========================================\n' "$VERSION" "$1"; }
submenu(){ local section=$1 choice
 while true; do
  header "$section"
  case $section in
   Manage) printf '1) Subscription\n2) Dashboard\n3) SSL & Domain\n4) Restart\n5) Logs\n6) Status\n0) Back\n';;
   Dashboard) printf '1) Change username\n2) Change password\n3) Public / Private\n0) Back\n';;
   'SSL & Domain') printf '1) Change domain\n2) Issue / retry SSL\n3) Renew SSL\n4) Certificate info\n0) Back\n';;
   Settings) printf '1) Monitoring\n2) Network Mode\n0) Back\n';;
   Monitoring) printf '1) Check interval\n2) Timeout\n3) Check method\n4) Status test URL\n5) IP test URL\n6) Download test URL\n7) Download timeout\n8) Subscription refresh interval\n9) Debug logs\n0) Back\n';;
   Appearance) printf '1) Dashboard title\n2) Logo (PNG)\n3) Favicon (ICO)\n4) Footer\n5) Default color theme\n6) Reset appearance\n0) Back\n';;
  esac
  choice=$(ask 'Select an option') || return 0; [[ $choice != 0 ]] || return 0
  case "$section:$choice" in
   Manage:1) run_action set_subscription;; Manage:2) submenu Dashboard;; Manage:3) submenu 'SSL & Domain';; Manage:4) run_action restart_service;; Manage:5) run_action compose logs --tail=100;; Manage:6) run_action status_service;;
   Dashboard:1) run_action set_username;; Dashboard:2) run_action set_password;; Dashboard:3) run_action set_public;;
   'SSL & Domain:1') run_action change_domain;; 'SSL & Domain:2') run_action ssl_retry;; 'SSL & Domain:3') run_action ssl_renew;; 'SSL & Domain:4') run_action ssl_info;;
   Settings:1) submenu Monitoring;; Settings:2) run_action set_network;;
   Monitoring:1) run_action set_number PROXY_CHECK_INTERVAL 'Check interval' 60;; Monitoring:2) run_action set_number PROXY_TIMEOUT 'Timeout' 10;; Monitoring:3) run_action set_method;; Monitoring:4) run_action set_url PROXY_STATUS_CHECK_URL 'Status test URL' 'http://cp.cloudflare.com/generate_204';; Monitoring:5) run_action set_url PROXY_IP_CHECK_URL 'IP test URL' 'https://api.ipify.org?format=text';; Monitoring:6) run_action set_url PROXY_DOWNLOAD_URL 'Download URL' 'https://proof.ovh.net/files/1Mb.dat';; Monitoring:7) run_action set_number PROXY_DOWNLOAD_TIMEOUT 'Download timeout' 60;; Monitoring:8) run_action set_number SUBSCRIPTION_UPDATE_INTERVAL 'Subscription refresh interval' 300;; Monitoring:9) run_action set_debug;;
   Appearance:1) run_action apply_change set_title;; Appearance:2) run_action apply_change set_asset logo;; Appearance:3) run_action apply_change set_asset favicon;; Appearance:4) run_action apply_change brand;; Appearance:5) run_action apply_change set_theme;; Appearance:6) if confirm 'Reset branding to defaults?'; then run_action apply_change reset_brand; fi;;
   *) echo 'Invalid option.'; wait_key;;
  esac
 done
}
menu(){ local choice state
 while true; do
  header 'Management menu'
  if installed; then
   state=$(docker inspect -f '{{.State.Status}}' config-checker 2>/dev/null || echo unknown)
   printf 'Service: %s | Network: %s\nDomain: https://%s\n\n' "$state" "$(network_current)" "$(cat "$DIR/domain")"
  else printf 'Service: Not installed\n\n'; fi
  printf '1) Install\n2) Uninstall\n3) Manage\n4) Settings\n5) Appearance\n0) Exit\n'
  choice=$(ask 'Select an option') || return 0
  case $choice in
   1) if installed; then echo 'Already installed. Use Manage or Settings.'; wait_key; else run_action install_service; fi;;
   2) run_action uninstall_service;;
   3|4|5) if need_install; then case $choice in 3) submenu Manage;; 4) submenu Settings;; 5) submenu Appearance;; esac; else wait_key; fi;;
   0) return 0;; *) echo 'Invalid option.'; wait_key;;
  esac
 done
}
# Menu by default, direct commands for convenience. No update option.
MODE=${1:-menu}
# Prevent concurrent managers from changing the same files.
exec 9>/run/lock/config-checker.lock
flock -n 9 || die "Another Config-Checker management session is active."
if installed; then
  if [[ ! -f $DIR/.manager-v2 && $MODE != uninstall && $MODE != --uninstall ]]; then ensure_v2; fi
  if [[ -f $DIR/.manager-v2 && $MODE != uninstall && $MODE != --uninstall ]]; then local_command; fi
fi
case $MODE in
 menu) menu;; install|--install) install_service;; uninstall|--uninstall) uninstall_service;; status|--status) need_install; status_service;; logs|--logs) need_install; compose logs --tail=100;; restart|--restart) need_install; restart_service;; --brand) need_install; apply_change brand;; --ssl) need_install; ssl_retry;; *) die 'Usage: config-checker [install|uninstall|status|logs|restart]';;
esac
