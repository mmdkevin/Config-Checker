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
# Management prompts differ from installation: Enter cancels rather than accepting a default.
ask_edit(){ local label=$1 current=${2:-} answer; read -r -p "$label${current:+ [$current]} (Enter = cancel): " answer </dev/tty || return 1; [[ $answer =~ ^[[:space:]]*$ ]] && answer=''; printf '%s' "$answer"; }
no_change(){ say 'No changes made.'; }
secret(){ local answer; read -r -s -p "$1: " answer </dev/tty || exit 1; printf '\n' >/dev/tty; printf '%s' "$answer"; }
compose(){ env -u SUBSCRIPTION_URL -u METRICS_PASSWORD -u WEB_PUBLIC -u METRICS_USERNAME -u PROXY_CHECK_METHOD -u PROXY_CHECK_INTERVAL -u PROXY_TIMEOUT -u PROXY_STATUS_CHECK_URL -u PROXY_IP_CHECK_URL -u PROXY_DOWNLOAD_URL -u PROXY_DOWNLOAD_TIMEOUT -u SUBSCRIPTION_UPDATE_INTERVAL -u LOG_LEVEL -u XRAY_LOG_LEVEL docker compose --project-directory "$DIR" -f "$DIR/compose.yml" --env-file "$DIR/.env" "$@"; }
health(){
 local i
 say 'Waiting for Xray Checker to become ready...'
 for ((i=0;i<60;i++)); do
   if curl -fs --noproxy '*' --max-time 2 http://127.0.0.1:2112/health >/dev/null 2>&1; then return 0; fi
   sleep 2
 done
 echo 'Health check failed: Xray Checker did not respond. Inspect logs (redact secrets).' >&2
 return 1
}
# Config-Checker v2.0 — manager identity (compatible with previous releases).
VERSION=2.3.1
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
write_native_assets(){
 # The old generated template is archived by migration, not served anymore.
 rm -f "$DIR/custom/index.html" "$DIR/custom/custom.css"
 cat > "$DIR/custom/cc-native.js" <<'CC_NATIVE_JS'
/* Config-Checker v2.3.1: additive localization for the unmodified upstream dashboard. */
(() => {
  'use strict';
  const brand = window.CC_BRAND || {};
  let storage; try { storage=window.localStorage; } catch {}
  const get = k => { try { return storage.getItem(k); } catch { return null; } };
  const put = (k,v) => { try { storage.setItem(k,v); } catch {} };
  const langKey = 'cc-language';
  let lang = get(langKey) === 'fa' ? 'fa' : 'en';
  // Set a first-visit default before the upstream scripts initialize, without
  // overriding an existing theme choice. Native theme handling remains intact.
  let firstTheme=false;
  if (['light','dark'].includes(brand.theme)) {
    try { firstTheme=!Object.keys(storage).some(k=>k!=='cc-theme'&&/theme/i.test(k)&&/^(light|dark|system|true|false|auto)$/.test(get(k)||'')); } catch {}
    if(firstTheme)put('theme',brand.theme);
  }
  const dictionary = new Map(Object.entries({
    'Server Status':'وضعیت سرورها','Status Dashboard':'داشبورد وضعیت','Xray Checker':'Xray Checker',
    'Overview':'نمای کلی','Statistics':'آمار','Total':'کل','Total Proxies':'کل کانفیگ‌ها','Total Servers':'کل سرورها','Total Configs':'کل کانفیگ‌ها','Total Configurations':'کل کانفیگ‌ها',
    'Online':'آنلاین','Offline':'آفلاین','All':'همه','All Servers':'همه سرورها','All Proxies':'همه کانفیگ‌ها','Active':'فعال','Inactive':'غیرفعال','Available':'در دسترس','Unavailable':'خارج از دسترس',
    'Servers':'سرورها','Proxies':'کانفیگ‌ها','Proxy Status':'وضعیت کانفیگ‌ها','Configurations':'کانفیگ‌ها','Configs':'کانفیگ‌ها','Status':'وضعیت','Name':'نام','Latency':'تأخیر','Avg Latency':'میانگین تأخیر','Average Latency':'میانگین تأخیر','Uptime':'زمان فعالیت','Success Rate':'نرخ موفقیت','Protocol':'پروتکل','All Protocols':'همه پروتکل‌ها','All Statuses':'همه وضعیت‌ها',
    'Search':'جستجو','Search...':'جستجو…','Search…':'جستجو…','Search servers...':'جستجوی سرورها…','Search servers…':'جستجوی سرورها…','Search servers':'جستجوی سرورها','Search proxies...':'جستجوی کانفیگ‌ها…','Search proxies…':'جستجوی کانفیگ‌ها…','Search proxies':'جستجوی کانفیگ‌ها','Search by name...':'جستجو بر اساس نام…','Search by name':'جستجو بر اساس نام','Search by name or address...':'جستجو بر اساس نام یا آدرس…','Search configurations...':'جستجوی کانفیگ‌ها…','Search configs...':'جستجوی کانفیگ‌ها…',
    'Sort':'مرتب‌سازی','Sort by':'مرتب‌سازی بر اساس','Sort by:':'مرتب‌سازی بر اساس:','Filter':'فیلتر','Filters':'فیلترها','Default':'پیش‌فرض','By Name':'بر اساس نام','By Latency':'بر اساس تأخیر','By Status':'بر اساس وضعیت','Name (A-Z)':'نام (A-Z)','Name (Z-A)':'نام (Z-A)','Name (A–Z)':'نام (A–Z)','Name (Z–A)':'نام (Z–A)','Latency (Low to High)':'تأخیر (کم به زیاد)','Latency (High to Low)':'تأخیر (زیاد به کم)','Latency (asc)':'تأخیر (صعودی)','Latency (desc)':'تأخیر (نزولی)','Online First':'ابتدا آنلاین‌ها','Offline First':'ابتدا آفلاین‌ها','Ascending':'صعودی','Descending':'نزولی',
    'Refresh':'بروزرسانی','Refresh Now':'بروزرسانی اکنون','Auto Refresh':'بروزرسانی خودکار','Auto-refresh':'بروزرسانی خودکار','Auto refresh':'بروزرسانی خودکار','Last updated':'آخرین بروزرسانی','Last Updated':'آخرین بروزرسانی','Last check':'آخرین بررسی','Last Check':'آخرین بررسی','Loading...':'در حال بارگذاری…','Loading…':'در حال بارگذاری…','Checking...':'در حال بررسی…','No servers found':'سروری پیدا نشد','No proxies found':'کانفیگی پیدا نشد','No matching servers':'سرور مطابق جستجو پیدا نشد','No matching proxies':'کانفیگ مطابق جستجو پیدا نشد','No results found':'نتیجه‌ای پیدا نشد','No results':'بدون نتیجه','No data':'بدون داده','Clear':'پاک کردن','Clear filters':'پاک کردن فیلترها','Clear search':'پاک کردن جستجو',
    'Dark':'تاریک','Light':'روشن','Dark mode':'حالت تاریک','Light mode':'حالت روشن','Dark Mode':'حالت تاریک','Light Mode':'حالت روشن','Toggle theme':'تغییر پوسته','Toggle Theme':'تغییر پوسته','Switch theme':'تغییر پوسته','Switch to light mode':'تغییر به حالت روشن','Switch to dark mode':'تغییر به حالت تاریک','Theme':'پوسته','Grid':'شبکه‌ای','List':'فهرستی','Grid view':'نمای شبکه‌ای','List view':'نمای فهرستی','Expand all':'باز کردن همه','Collapse all':'بستن همه','Details':'جزئیات','Show details':'نمایش جزئیات','Hide details':'پنهان کردن جزئیات','Copy':'کپی','Copy URL':'کپی لینک','Copy link':'کپی لینک','Copied!':'کپی شد!','Close':'بستن',
    'System Information':'اطلاعات سیستم','System Info':'اطلاعات سیستم','Version':'نسخه','Check Interval':'فاصله بررسی','Check interval':'فاصله بررسی','Check Method':'روش بررسی','Check method':'روش بررسی','Timeout':'مهلت پاسخ','Subscription Update':'بروزرسانی اشتراک','Subscription update':'بروزرسانی اشتراک','Update Interval':'فاصله بروزرسانی','Simulate Latency':'شبیه‌سازی تأخیر','Enabled':'فعال','Disabled':'غیرفعال','Host':'میزبان','Port':'پورت','Metrics':'متریک‌ها','Health':'سلامت سرویس','API':'API','Documentation':'مستندات','Source Code':'کد منبع','Powered by':'قدرت گرفته از','Powered by Xray Checker':'قدرت گرفته از Xray Checker','All systems operational':'همه سرویس‌ها فعال هستند','All Systems Operational':'همه سرویس‌ها فعال هستند','Operational':'فعال','Degraded':'اختلال','Unknown':'نامشخص','Pending':'در انتظار','Not checked':'بررسی نشده','n/a':'نامشخص','N/A':'نامشخص'
  }).map(([k,v])=>[k.toLowerCase(),v]));
  function translation(s) {
    const t=s.trim();
    if (!t) return s;
    let v=dictionary.get(t.toLowerCase());
    if (!v) {
      const p=[[/^Showing (\d+) of (\d+)(?: (?:servers|proxies|configs))?$/i,(_,a,b)=>`نمایش ${a} از ${b}`], [/^Last updated:\s*(.+)$/i,(_,a)=>`آخرین بروزرسانی: ${a}`], [/^Auto[- ]refresh(?: every)? (\d+)\s*(?:seconds|sec|s)$/i,(_,a)=>`بروزرسانی خودکار هر ${a} ثانیه`], [/^(\d+)\s+online$/i,(_,a)=>`${a} آنلاین`], [/^(\d+)\s+offline$/i,(_,a)=>`${a} آفلاین`], [/^(\d+)\s+(?:servers|proxies|configs)$/i,(_,a)=>`${a} کانفیگ`]];
      for (const [r,f] of p) if (r.test(t)) { v=t.replace(r,f); break; }
    }
    return v ? s.replace(t,v) : s;
  }
  // Keep the original text node and attribute values, not the HTML. This
  // preserves events, icons, Alpine bindings and all native layout elements.
  const originals=new WeakMap(), attributes=new WeakMap();
  const ignored='script,style,noscript,svg,code,pre,textarea,[contenteditable=true],#cc-language-button,[data-cc-brand],.proxy-name,.server-name,.config-name,.endpoint-name,[x-text*=".name" i],[x-text*=".groupName" i],[x-text*=".stableId" i]';
  function patchText(n) {
    if (!n.parentElement || n.parentElement.closest(ignored)) return;
    const current=n.nodeValue; const prev=originals.get(n);
    const original=prev && current===prev.rendered ? prev.original : current;
    const rendered=lang==='fa'?translation(original):original;
    if(rendered!==original && n.parentElement.tagName==='OPTION' && !n.parentElement.hasAttribute('value')) n.parentElement.setAttribute('value',n.parentElement.value);
    if (rendered!==original || prev) originals.set(n,{original,rendered});
    if (rendered!==current) n.nodeValue=rendered;
  }
  function patchAttr(el,key) {
    const current=el.getAttribute(key); if(current===null || el.closest(ignored)) return;
    const saved=attributes.get(el)||{};const prev=saved[key];
    const original=prev && current===prev.rendered?prev.original:current;
    const rendered=lang==='fa'?translation(original):original;
    if (rendered!==original||prev){saved[key]={original,rendered};attributes.set(el,saved);}
    if(rendered!==current)el.setAttribute(key,rendered);
  }
  function mountButton(){
    if(document.getElementById('cc-language-button'))return;
    if(new URLSearchParams(location.search).get('hideHeader')==='true')return;
    const header=document.querySelector('header,.header,.page-header,.dashboard-header');
    const buttons=[...(header||document).querySelectorAll('button')];
    const signature=e=>[e.id,e.className,e.title,e.getAttribute('aria-label'),e.getAttribute('x-on:click'),e.getAttribute('@click'),e.getAttribute('onclick')].join(' ');
    // Start from the actual Auto control, not an arbitrary theme-related button.
    const autoButton=buttons.find(e=>/^(auto|خودکار)$/i.test(e.textContent.trim()))||buttons.find(e=>/auto.?refresh/i.test(signature(e)));
    if(!autoButton)return;
    const isTheme=e=>/theme|dark mode|light mode|toggle.?dark|پوسته/i.test(signature(e));
    let themeButton, group=autoButton.parentElement, autoItem=autoButton, themeItem;
    // Prefer the nearest shared container; do not move the controls out of their native scope.
    for(let depth=0;group&&depth<4;depth++,group=group.parentElement){
      const peers=[...group.querySelectorAll('button')].filter(e=>e!==autoButton);
      themeButton=peers.find(isTheme)||(peers.length===1?peers[0]:null);
      if(themeButton){
        autoItem=[...group.children].find(e=>e===autoButton||e.contains(autoButton));
        themeItem=[...group.children].find(e=>e===themeButton||e.contains(themeButton));
        if(autoItem&&themeItem&&autoItem!==themeItem)break;
      }
      themeButton=null;
      if(group===header)break;
    }
    if(!themeButton||!group)return;
    const button=document.createElement('button');button.type='button';button.id='cc-language-button';button.setAttribute('translate','no');
    if(typeof themeButton.className==='string')button.className=themeButton.className;
    Object.assign(button.style,{fontFamily:'inherit',fontWeight:'600',fontSize:'12px',minWidth:'36px',minHeight:'32px',padding:'4px 8px',cursor:'pointer',direction:'ltr',flex:'0 0 auto',margin:'0'});
    const style=getComputedStyle(group);
    // If controls share a justify-between header or a stretched flex group,
    // keep the existing Auto/theme elements together in one compact flex item.
    if(autoItem.nextElementSibling===themeItem && (group.children.length>2||/space-(between|around|evenly)/.test(style.justifyContent))){
      const wrap=document.createElement('div');wrap.id='cc-header-controls';
      Object.assign(wrap.style,{display:'inline-flex',alignItems:'center',gap:parseFloat(style.columnGap)>0?style.columnGap:'8px',flex:'0 0 auto',marginInlineStart:'auto'});
      group.insertBefore(wrap,autoItem);wrap.append(autoItem,themeItem,button);
    } else {
      themeItem.insertAdjacentElement('afterend',button);
      if(!parseFloat(style.columnGap))button.style.marginInlineStart='8px';
    }
    button.addEventListener('click',()=>{lang=lang==='fa'?'en':'fa';put(langKey,lang);apply();});
    if(firstTheme){
      firstTheme=false;
      requestAnimationFrame(()=>{
        const root=document.documentElement;
        const current=root.getAttribute('data-theme')||document.body.getAttribute('data-theme');
        if(themeButton && ['light','dark'].includes(current) && current!==brand.theme) themeButton.click();
      });
    }
  }
  function branding(){
    if(typeof brand.title==='string' && brand.title){
      const h=document.querySelector('header h1,.header h1,.header-title h1,h1');
      if(h && !h.hasAttribute('data-cc-brand')){
        const n=[...h.childNodes].find(n=>n.nodeType===3&&n.nodeValue.trim());
        if(n){n.nodeValue=brand.title;h.setAttribute('data-cc-brand','title');}
        else if(h.childElementCount===0){h.textContent=brand.title;h.setAttribute('data-cc-brand','title');}
        else {const t=[...h.querySelectorAll('span')].find(x=>x.childElementCount===0&&x.textContent.trim());if(t){t.textContent=brand.title;t.setAttribute('data-cc-brand','title');}}
      }
      if(document.title!==brand.title)document.title=brand.title;
    }
    // Preserve technical status information; customize only the native attribution footer.
    if(brand.footerMode==='hide'||brand.footerMode==='custom'){
      const link=[...document.querySelectorAll('a[href]')].find(a=>/github\.com\/kutovoys\/xray-checker\/?(?:[?#].*)?$/i.test(a.href));
      const footer=document.querySelector('footer,.footer');
      const target=link?.closest('footer,.footer,.footer-text,.footer-content')||link?.parentElement||footer;
      if(target&&!target.hasAttribute('data-cc-brand')){
        target.setAttribute('data-cc-brand','footer');
        if(brand.footerMode==='hide') target.style.setProperty('display','none','important');
        else target.textContent=String(brand.footerText||'');
      }
    }
  }
  let observer,queued=false;
  function apply(){
    queued=false;if(observer)observer.disconnect();
    document.documentElement.lang=lang;
    mountButton();branding();
    const b=document.getElementById('cc-language-button');if(b){b.textContent=lang==='fa'?'EN':'FA';b.title=lang==='fa'?'English':'فارسی';b.setAttribute('aria-label',lang==='fa'?'Switch to English':'تغییر زبان به فارسی');}
    const walker=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT);
    while(walker.nextNode())patchText(walker.currentNode);
    document.querySelectorAll('[placeholder],[title],[aria-label]').forEach(e=>['placeholder','title','aria-label'].forEach(k=>patchAttr(e,k)));
    // Preserve the native grid/order and direction. Persian text itself is bidi.
    if(observer)observer.observe(document.body,{subtree:true,childList:true,characterData:true,attributes:true,attributeFilter:['placeholder','title','aria-label']});
  }
  function init(){if(!document.body)return;observer=new MutationObserver(()=>{if(!queued){queued=true;requestAnimationFrame(apply);}});apply();}
  if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',init,{once:true});else init();
})();
CC_NATIVE_JS
 chmod 644 "$DIR/custom/cc-native.js"
 # Ensure a public settings file exists; it must never contain credentials.
 local footer_mode
 footer_mode=$(brand_get footerMode hide)
 [[ $footer_mode == custom ]] || footer_mode=hide
 brand_set footerMode "$footer_mode"
}
# Inject only scripts into upstream HTML; never replace the dashboard template.
patch_nginx(){
 python3 - "$SITE" <<'CC_NGINX_PY' || return 1
import pathlib,re,sys
p=pathlib.Path(sys.argv[1]); s=p.read_text()
# Replace the exact managed injection from v2.1/v2.2; refuse unknown custom directives.
managed=r'''(?m)^([ \t]*)sub_filter '<head>' '<head><script src="/static/cc-brand\.js(?:\?v=[0-9.]+)?"></script><script src="/static/cc-native\.js(?:\?v=[0-9.]+)?"></script>';[ \t]*$'''
replacement='''sub_filter '<head>' '<head><script src="/static/cc-brand.js?v=2.3.1"></script><script src="/static/cc-native.js?v=2.3.1"></script>';'''
if 'cc-native.js' in s:
 if len(re.findall(managed,s))!=1: raise SystemExit('Unknown dashboard injection; refusing to overwrite it.')
 p.write_text(re.sub(managed,lambda m:m.group(1)+replacement,s)); raise SystemExit(0)
pattern=r'(?m)^([ \t]*)proxy_pass http://127\.0\.0\.1:2112;[ \t]*$'
if len(re.findall(pattern,s))!=1: raise SystemExit('Expected one managed Nginx proxy location; use Issue SSL for a partial install.')
def patch(m):
 i=m.group(1)
 return m.group(0)+'\n'+i+'proxy_set_header Accept-Encoding "";\n'+i+replacement+'\n'+i+'sub_filter_once on;'
p.write_text(re.sub(pattern,patch,s))
CC_NGINX_PY
 nginx -t
}
# The small settings file contains only public branding, never credentials.
brand_set(){ printf '%s' "$2" | python3 -c 'import json,sys,pathlib; p=pathlib.Path(sys.argv[1]); d=json.loads(p.read_text()) if p.exists() else {}; k=sys.argv[2]; v=sys.stdin.read(); d[k]=v; data=json.dumps(d,ensure_ascii=True); j=p.parent/"custom/cc-brand.js"; js="window.CC_BRAND = "+data+";\n"; exec("if not p.exists() or p.read_text()!=data: p.write_text(data)\nif not j.exists() or j.read_text()!=js: j.write_text(js)"); j.chmod(0o644)' "$DIR/branding.json" "$1"; }
brand_get(){ python3 -c 'import json,sys,pathlib; p=pathlib.Path(sys.argv[1]); print((json.loads(p.read_text()).get(sys.argv[2],sys.argv[3]) if p.exists() else sys.argv[3]),end="")' "$DIR/branding.json" "$1" "${2:-}"; }
brand(){
 local choice val current
 current=$(brand_get footerMode hide)
 choice=$(ask_edit 'Footer: 1=hide, 2=custom text' "$current") || return 1
 [[ -n $choice ]] || { no_change; return 0; }
 case $choice in
 1) [[ $current != hide ]] || { no_change; return 0; }; apply_change brand_set footerMode hide;;
 2) val=$(ask_edit 'Footer text' "$(brand_get footerText '')") || return 1
    [[ -n $val ]] || { no_change; return 0; }
    if [[ $current == custom && $val == "$(brand_get footerText '')" ]]; then no_change; return 0; fi
    apply_change set_custom_footer "$val";;
 *) die 'Invalid footer choice.';; esac
}
set_custom_footer(){ brand_set footerText "$1"; brand_set footerMode custom; }
# Compare actual changes before touching the container. Appearance assets are bind-mounted.
apply_change(){
 local backup rc=0 pid
 backup=$(mktemp -d /var/tmp/cc-change.XXXXXXXX)
 cp -a "$DIR/.env" "$DIR/compose.yml" "$DIR/custom" "$backup/"
 [[ ! -f $DIR/branding.json ]] || cp -a "$DIR/branding.json" "$backup/"
 ( set -Eeuo pipefail
   "$@"
   if ! cmp -s "$DIR/.env" "$backup/.env" || ! cmp -s "$DIR/compose.yml" "$backup/compose.yml"; then
     compose config --quiet
     touch "$backup/restart-attempted"
     compose up -d --force-recreate --pull never
     health; check_security
   elif diff -qr "$DIR/custom" "$backup/custom" >/dev/null && { cmp -s "$DIR/branding.json" "$backup/branding.json" || [[ ! -e $DIR/branding.json && ! -e $backup/branding.json ]]; }; then
     touch "$backup/no-change"; exit 0
   fi
   if [[ -f /etc/letsencrypt/live/$(cat "$DIR/domain")/fullchain.pem ]]; then verify_ui; fi
 ) &
 pid=$!
 if wait "$pid"; then
   if [[ -f $backup/no-change ]]; then no_change; else say 'Settings saved.'; fi
   rm -rf -- "$backup"; return 0
 else rc=$?; fi
 echo 'Change failed. Restoring previous configuration.' >&2
 cp -a "$backup/.env" "$backup/compose.yml" "$DIR/"
 # Restore files in place: replacing the bind-mounted directory would leave
 # a running container looking at the old directory inode.
 find "$DIR/custom" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
 cp -a "$backup/custom/." "$DIR/custom/"
 if [[ -f $backup/branding.json ]]; then cp -a "$backup/branding.json" "$DIR/"; else rm -f "$DIR/branding.json"; fi
 if [[ ! -f $backup/restart-attempted ]]; then rm -rf -- "$backup"
 elif compose up -d --force-recreate --pull never && health && check_security; then rm -rf -- "$backup"
 else echo "Rollback needs attention. Backup: $backup" >&2; fi
 return "$rc"
}
# Migrate v1/v2 in place, keeping the image, credentials, domain and TLS.
prepare_native(){
 local oldcss=$DIR/custom/custom.css oldimage mode k v
 if [[ ! -f $DIR/.manager-v2 ]]; then
   [[ ! -e $DIR/custom/index.html ]] || die 'Unrecognized custom template. Back it up and remove it before migration.'
   oldimage=$(image_current); mode=$(network_current)
   if [[ -f $oldcss && ! -f $DIR/branding.json ]]; then
    python3 - "$oldcss" "$DIR/branding.json" <<'CC_BRAND_PY'
import sys,pathlib,re,json
css=pathlib.Path(sys.argv[1]).read_text(); d={'footerMode':'original'}
m=re.search(r'content:\s*"((?:\\.|[^"\\])*)"',css)
if m: d={'footerMode':'custom','footerText':re.sub(r'\\([0-9a-fA-F]{1,6})\s?',lambda m:chr(int(m[1],16)),m[1])}
elif re.search(r'display:\s*none\s*!important',css): d={'footerMode':'hide'}
pathlib.Path(sys.argv[2]).write_text(json.dumps(d))
CC_BRAND_PY
   fi
   for k in METRICS_USERNAME PROXY_CHECK_METHOD PROXY_CHECK_INTERVAL PROXY_TIMEOUT PROXY_STATUS_CHECK_URL PROXY_IP_CHECK_URL PROXY_DOWNLOAD_URL PROXY_DOWNLOAD_TIMEOUT SUBSCRIPTION_UPDATE_INTERVAL LOG_LEVEL XRAY_LOG_LEVEL; do
     v=$(awk -v k="$k:" '$1==k { $1=""; sub(/^[[:space:]]+/, ""); print; exit }' "$DIR/compose.yml")
     if [[ $v == \"*\" ]]; then v=${v:1:${#v}-2}; fi
     if [[ -n $v && $v != *'${'* && $v != *\\* && $v != *\'* && -z $(env_get "$k" '') ]]; then env_set "$k" "$v"; fi
   done
   write_compose "$mode" "$oldimage"
 else
   # Only remove the template produced by our previous manager, not arbitrary HTML.
   if [[ -f $DIR/custom/index.html ]] && ! grep -Fq 'id="cc-footer"' "$DIR/custom/index.html"; then
     die 'Unrecognized custom template. Back it up and remove it before migration.'
   fi
 fi
 write_native_assets
}
ensure_native_legacy(){
 [[ -f $DIR/.manager-native-v22 ]] && return 0
 if [[ -f $DIR/.manager-native-v21 ]]; then
   confirm 'Apply v2.2 dashboard and manager fixes (keep existing settings)?' || return 1
   apply_change write_native_assets || return 1
   touch "$DIR/.manager-native-v22"
   say 'v2.2 fixes applied.'
   return 0
 fi
 confirm 'Restore the original Xray Checker UI and add FA/EN? Keep current settings and SSL?' || return 1
 local backup pid rc=0
 [[ -f $SITE && -L $LINK && $(readlink -f "$LINK") == "$SITE" ]] || die 'Managed Nginx site missing. Inspect before migration.'
 backup=$(mktemp -d /var/tmp/cc-native-backup.XXXXXXXX)
 cp -a "$DIR/.env" "$DIR/compose.yml" "$DIR/custom" "$DIR/domain" "$SITE" "$backup/"
 [[ ! -f $DIR/branding.json ]] || cp -a "$DIR/branding.json" "$backup/"
 say "Private migration backup: $backup"
 ( set -Eeuo pipefail; prepare_native; patch_nginx; compose config --quiet; compose up -d --force-recreate --pull never; health; check_security; systemctl reload nginx; verify_ui ) &
 pid=$!
 if wait "$pid"; then
   printf '%s\n' "$backup" > "$DIR/native-migration-backup"
   touch "$DIR/.manager-native-v21" "$DIR/.manager-native-v22"
   local_command
   say 'Original dashboard restored. FA/EN assets installed.'
 else
   rc=$?; echo 'Migration failed. Restoring previous files.' >&2
   cp -a "$backup/.env" "$backup/compose.yml" "$DIR/"
   rm -rf "$DIR/custom"; cp -a "$backup/custom" "$DIR/custom"
   if [[ -f $backup/branding.json ]]; then cp -a "$backup/branding.json" "$DIR/"; else rm -f "$DIR/branding.json"; fi
   cp -a "$backup/$(basename "$SITE")" "$SITE"
   compose up -d --force-recreate --pull never && health && check_security || echo "Container rollback needs attention: $backup" >&2
   nginx -t && systemctl reload nginx || echo "Nginx rollback needs attention: $backup" >&2
   return "$rc"
 fi
}
# Update only the web assets and managed Nginx injection; no container restart.
ensure_native(){
 if [[ -f $DIR/.manager-native-v231 ]] && grep -Fq 'Config-Checker v2.3.1:' "$DIR/custom/cc-native.js" && grep -Fq 'cc-native.js?v=2.3.1' "$SITE"; then return 0; fi
 ensure_native_legacy || return 1
 local backup pid rc=0
 [[ -f $SITE && -L $LINK && $(readlink -f "$LINK") == "$SITE" ]] || die 'Managed Nginx site missing. Inspect before migration.'
 backup=$(mktemp -d /var/tmp/cc-web-v231.XXXXXXXX)
 cp -a "$DIR/custom" "$SITE" "$backup/"
 [[ ! -f $DIR/branding.json ]] || cp -a "$DIR/branding.json" "$backup/"
 say 'Applying v2.3.1 dashboard fixes (no container restart)...'
 ( set -Eeuo pipefail; write_native_assets; patch_nginx; systemctl reload nginx; verify_ui_revision ) &
 pid=$!
 if wait "$pid"; then
   touch "$DIR/.manager-native-v231"
   rm -rf -- "$backup"
   say 'v2.3.1 dashboard fixes applied. Refresh your browser.'
 else
   rc=$?; echo 'Dashboard update failed; restoring previous files.' >&2
   find "$DIR/custom" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
   cp -a "$backup/custom/." "$DIR/custom/"
   if [[ -f $backup/branding.json ]]; then cp -a "$backup/branding.json" "$DIR/"; else rm -f "$DIR/branding.json"; fi
   cp -a "$backup/$(basename "$SITE")" "$SITE"
   if nginx -t && systemctl reload nginx; then rm -rf -- "$backup"; else echo "Nginx rollback needs attention: $backup" >&2; fi
   return "$rc"
 fi
}
verify_ui_revision(){ verify_ui "${1:-$(cat "$DIR/domain")}" 2.3.1; }
# Verify injection on the real dashboard, including private mode without exposing credentials.
verify_ui_once(){
 local d auth response asset revision=${2:-$VERSION} suffix=''
 [[ -z $revision ]] || suffix="?v=$revision"
 d=${1:-$(cat "$DIR/domain")}
 local -a route=(--noproxy "*" --http1.1 --header "Connection: close" --silent --show-error --fail --connect-timeout 5 --max-time 10 --resolve "$d:443:127.0.0.1")
 # curl reads credentials from stdin (not the process list).
 auth=$(python3 - "$DIR/.env" <<'CC_AUTH_PY'
import pathlib,re,sys,json
v={}
for line in pathlib.Path(sys.argv[1]).read_text().splitlines():
 m=re.match(r'^\s*(METRICS_USERNAME|METRICS_PASSWORD)\s*=\s*(.*)$',line)
 if m:
  x=m[2].strip(); v[m[1]]=x[1:-1] if len(x)>1 and x[0]==x[-1] and x[0] in "'\"" else x
print('user = '+json.dumps(v.get('METRICS_USERNAME','admin')+':'+v.get('METRICS_PASSWORD',''),ensure_ascii=False))
CC_AUTH_PY
 )
 response=$(printf '%s\n' "$auth" | curl --config - "${route[@]}" "https://$d/") || { echo "HTTPS dashboard request failed (/)." >&2; return 1; }
 [[ $response == *"/static/cc-native.js$suffix"* && $response == *"/static/cc-brand.js$suffix"* ]] || { echo 'Native scripts not injected into dashboard.' >&2; return 1; }
 asset=$(printf '%s\n' "$auth" | curl --config - "${route[@]}" "https://$d/static/cc-native.js$suffix") || { echo "HTTPS asset request failed (cc-native.js)." >&2; return 1; }
 [[ $asset == *'cc-language-button'* && $asset == "$(cat "$DIR/custom/cc-native.js")" ]] || { echo 'Native JavaScript asset not served.' >&2; return 1; }
 asset=$(printf '%s\n' "$auth" | curl --config - "${route[@]}" "https://$d/static/cc-brand.js$suffix") || { echo "HTTPS asset request failed (cc-brand.js)." >&2; return 1; }
 [[ $asset == *'window.CC_BRAND'* && $asset == "$(cat "$DIR/custom/cc-brand.js")" ]] || { echo 'Branding asset not served.' >&2; return 1; }
}
# A successful nginx reload command does not mean the new workers are ready yet.
# Retry full content validation; never accept partial TLS responses or bypass certificate checks.
verify_ui(){
 local attempt details
 for ((attempt=1; attempt<=6; attempt++)); do
   if details=$(verify_ui_once "$@" 2>&1); then return 0; fi
   if ((attempt < 6)); then sleep 2; fi
 done
 printf 'Dashboard verification failed after %s attempts. Last error:\n%s\n' "$((attempt-1))" "$details" >&2
 return 1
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
if ! patch_nginx; then cp "$DIR/nginx-before-tls.conf" "$SITE"; die 'TLS Nginx configuration failed; Previous site file restored.'; fi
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
brand_set footerMode hide
write_native_assets
write_compose host
touch "$DIR/.manager-native-v21" "$DIR/.manager-native-v22"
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
verify_ui_revision
touch "$DIR/.manager-native-v231"
say 'Installation complete'
printf 'Dashboard: https://%s\nMetrics user: admin\nCredentials: %s/.env (root only)\nSource: https://%s/source\n' "$domain" "$DIR" "$domain"
if [[ $generated == true ]]; then printf 'Generated password stored in .env; not printed to terminal.\n'; fi

}
# Empty input or an unchanged value does not save or recreate anything.
set_env_changed(){ local key=$1 val=$2 default=${3:-}; if [[ $val == "$(env_get "$key" "$default")" ]]; then no_change; return 0; fi; apply_change env_set "$key" "$val"; }
set_subscription(){ local val; val=$(secret 'New subscription URL (hidden; Enter = cancel)'); [[ -n $val ]] || { no_change; return 0; }; valid_url "$val" || die 'Invalid URL.'; set_env_changed SUBSCRIPTION_URL "$val"; }
set_password(){ local val; val=$(secret 'New password (Enter = cancel)'); [[ -n $val ]] || { no_change; return 0; }; valid_password "$val" || die 'At least 12 characters; no quote or backslash.'; set_env_changed METRICS_PASSWORD "$val"; }
set_username(){ local val; val=$(ask_edit 'New username' "$(env_get METRICS_USERNAME admin)"); [[ -n $val ]] || { no_change; return 0; }; [[ $val =~ ^[a-zA-Z0-9_.-]{1,64}$ ]] || die 'Invalid username.'; set_env_changed METRICS_USERNAME "$val" admin; }
set_public(){ local val current; current=$(env_get WEB_PUBLIC true); val=$(ask_edit 'Public dashboard without login? y/n' "$([[ $current == true ]] && echo y || echo n)"); [[ -n $val ]] || { no_change; return 0; }; case $val in y|Y) val=true;; n|N) val=false;; *) die 'Answer y or n.';; esac; set_env_changed WEB_PUBLIC "$val" true; }
set_number(){ local val; val=$(ask_edit "$2 (seconds)" "$(env_get "$1" "$3")"); [[ -n $val ]] || { no_change; return 0; }; valid_num "$val" || die 'Enter a number between 1 and 86400.'; set_env_changed "$1" "$val" "$3"; }
set_method(){ local val; val=$(ask_edit 'Check method (status/ip/download)' "$(env_get PROXY_CHECK_METHOD status)"); [[ -n $val ]] || { no_change; return 0; }; [[ $val == status || $val == ip || $val == download ]] || die 'Invalid check method.'; set_env_changed PROXY_CHECK_METHOD "$val" status; }
set_title(){ local val; val=$(ask_edit 'Dashboard title (type - to use subscription name)' "$(brand_get title -)"); [[ -n $val ]] || { no_change; return 0; }; [[ $val != - ]] || val=''; [[ $val != "$(brand_get title '')" ]] || { no_change; return 0; }; apply_change brand_set title "$val"; }
set_theme(){ local val; val=$(ask_edit 'Default theme (dark/light)' "$(brand_get theme dark)"); [[ -n $val ]] || { no_change; return 0; }; [[ $val == dark || $val == light ]] || die 'Invalid theme.'; [[ $val != "$(brand_get theme dark)" ]] || { no_change; return 0; }; apply_change brand_set theme "$val"; }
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
ssl_retry(){ [[ -f $SITE && -L $LINK ]] || die "Nginx site missing. Inspect partial installation before retrying."; domain=$(cat "$DIR/domain"); ssl_email; email=$(cat "$DIR/email"); enable_tls; verify_ui; }
change_domain(){
 local old new save rc=0 config
 old=$(cat "$DIR/domain"); new=$(ask_edit 'New domain (DNS must already point here)' "$old"); [[ -n $new ]] || { no_change; return 0; }; new=${new,,}; valid_domain "$new" || die 'Invalid domain.'; [[ $new != "$old" ]] || { echo 'No change.'; return; }
 config=$(nginx -T 2>&1) || die 'Existing Nginx config invalid.'
 if awk -v d="$new" '$1=="server_name" {for(i=2;i<=NF;i++){v=$i; sub(/;$/, "", v); if(v==d) found=1}} END{exit !found}' <<< "$config"; then die 'Domain already exists in Nginx.'; fi
 ssl_email; email=$(cat "$DIR/email"); confirm 'Temporarily switch dashboard to new domain for certificate issuance?' || return 0
 save=$(mktemp /var/tmp/cc-nginx.XXXXXXXX); cp "$SITE" "$save"; domain=$new
 set +e
 ( set -e; http_site; nginx -t; systemctl reload nginx; enable_tls; verify_ui "$domain" )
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
 if [[ -f $DIR/native-migration-backup ]]; then
   backup=$(cat "$DIR/native-migration-backup")
   if [[ $backup =~ ^/var/tmp/cc-native-backup\.[a-zA-Z0-9]+$ && -d $backup && ! -L $backup && -O $backup ]]; then
     if confirm "Delete private native migration backup ($backup), including credentials?"; then rm -rf -- "$backup"; else say "Private backup retained: $backup"; fi
   fi
 fi
 rm -rf -- "$DIR"
 if [[ -f $LOCAL ]] && grep -Fq 'Config-Checker v2.0 — manager' "$LOCAL"; then rm -f "$LOCAL"; fi
 say 'Config-Checker removed. Shared Docker/Nginx/Certbot, DNS, shared hash setting, and any backups not selected for deletion were preserved.'
}
restart_service(){ compose restart; health; check_security; }
# Run operations in a separate shell so a failed command returns to the menu.
run_action(){ local rc; set +e; ( set -Eeuo pipefail; "$@" ); rc=$?; set -e; ((rc==0)) || printf '\nOperation failed (exit %s).\n' "$rc" >&2; wait_key; }
header(){ [[ ! -t 1 || ${TERM:-dumb} == dumb ]] || clear; printf '\n========================================\n  CONFIG-CHECKER  v%s\n  %s\n========================================\n' "$VERSION" "$1"; }
submenu(){ local section=$1 choice
 while true; do
  header "$section"
  case $section in
   Manage) printf '1) Subscription\n2) Dashboard\n3) SSL & Domain\n4) Restart\n5) Logs\n\nPress Enter to go back.\n';;
   Subscription) printf '1) Change Subscription\n2) Refresh Interval\n\nPress Enter to go back.\n';;
   Dashboard) printf '1) Change Username\n2) Change Password\n3) Public / Private\n\nPress Enter to go back.\n';;
   'SSL & Domain') printf '1) Change Domain\n2) Issue SSL\n\nPress Enter to go back.\n';;
   Monitoring) printf '1) Check Interval\n2) Check Method\n\nPress Enter to go back.\n';;
   Appearance) printf '1) Dashboard Title\n2) Footer Settings\n3) Default Theme\n\nPress Enter to go back.\n';;
  esac
  choice=$(ask 'Select an option') || return 0; [[ -n $choice && $choice != 0 ]] || return 0
  case "$section:$choice" in
   Manage:1) submenu Subscription;; Manage:2) submenu Dashboard;; Manage:3) submenu 'SSL & Domain';; Manage:4) run_action restart_service;; Manage:5) run_action compose logs --tail=100;;
   Subscription:1) run_action set_subscription;; Subscription:2) run_action set_number SUBSCRIPTION_UPDATE_INTERVAL 'Refresh interval' 300;;
   Dashboard:1) run_action set_username;; Dashboard:2) run_action set_password;; Dashboard:3) run_action set_public;;
   'SSL & Domain:1') run_action change_domain;; 'SSL & Domain:2') run_action ssl_retry;;
   Monitoring:1) run_action set_number PROXY_CHECK_INTERVAL 'Check interval' 60;; Monitoring:2) run_action set_method;;
   Appearance:1) run_action set_title;; Appearance:2) run_action brand;; Appearance:3) run_action set_theme;;
   *) echo 'Invalid option.'; wait_key;;
  esac
 done
}
menu(){ local choice state
 while true; do
  header 'Management menu'
  if installed; then
   state=$(docker inspect -f '{{.State.Status}}' config-checker 2>/dev/null || echo unknown)
   printf 'Service: %s\nDomain: https://%s\n\n' "$state" "$(cat "$DIR/domain")"
  else printf 'Service: Not installed\n\n'; fi
  printf '1) Install\n2) Uninstall\n3) Manage\n4) Monitoring\n5) Appearance\n\nPress Enter to exit.\n'
  choice=$(ask 'Select an option') || return 0
  case $choice in
   1) if installed; then echo 'Already installed. Use Manage or Monitoring.'; wait_key; else run_action install_service; fi;;
   2) run_action uninstall_service;;
   3|4|5) if need_install; then case $choice in 3) submenu Manage;; 4) submenu Monitoring;; 5) submenu Appearance;; esac; else wait_key; fi;;
   0|'') return 0;; *) echo 'Invalid option.'; wait_key;;
  esac
 done
}
# Menu by default. Keep only the approved direct management actions.
MODE=${1:-menu}
exec 9>/run/lock/config-checker.lock
flock -n 9 || die 'Another Config-Checker management session is active.'
if installed && [[ $MODE != uninstall && $MODE != --uninstall ]]; then
  ensure_native
  local_command
fi
case $MODE in
 menu) menu;; install|--install) install_service;; uninstall|--uninstall) uninstall_service;; logs|--logs) need_install; compose logs --tail=100;; restart|--restart) need_install; restart_service;; --brand) need_install; brand;; --ssl) need_install; ssl_retry;; *) die 'Usage: config-checker [install|uninstall|logs|restart]';;
esac
