<div dir="rtl">

# Config Checker Installer

نصب خودکار داشبورد مانیتورینگ کانفیگ‌های VPN با Docker، Nginx و HTTPS. این پروژه یک نصب‌کننده مستقل برای [Xray Checker](https://github.com/kutovoys/xray-checker) است، نه جایگزین هسته آن.

## پیش‌نیازها

- سرور Ubuntu یا Debian با systemd و دسترسی root
- رکورد A دامنه که به IPv4 سرور اشاره کند (برای صدور اولیه SSL بهتر است CDN خاموش باشد). اگر AAAA دارید، باید IPv6 به‌درستی به همین سرویس برسد؛ در غیر این صورت آن را حذف کنید.
- پورت‌های 80 و 443 از اینترنت در دسترس باشند و Nginx بتواند روی آن‌ها سرویس دهد.
- دسترسی سرور به مخازن APT، Docker Hub، Let's Encrypt و لینک اشتراک
- نصب تازه؛ برای جلوگیری از تداخل، اسکریپت روی نصب دستی قبلی اجرا نمی‌شود.

## نصب

</div>

```bash
# Run on the VPS as root, after uploading install.sh
bash install.sh
```

<div dir="rtl">

در زمان نصب دامنه، لینک اشتراک، رمز Metrics (اختیاری)، ایمیل SSL، عمومی یا خصوصی بودن داشبورد و حالت فوتر پرسیده می‌شود. در صورت خالی گذاشتن رمز، یک رمز تصادفی ساخته و در فایل محافظت‌شده ذخیره می‌شود. اسکریپت DNS یا فایروال ارائه‌دهنده را تغییر نمی‌دهد.

## مدیریت

</div>

```bash
bash install.sh --status  # Container and local health
bash install.sh --update  # Pull current upstream image
bash install.sh --brand   # Hide, customize or restore footer
bash install.sh --ssl     # Retry TLS after DNS/ACME issues
```

<div dir="rtl">

فایل‌های نصب در مسیر زیر قرار می‌گیرند. برای تغییر لینک یا رمز، فایل محیط را با دسترسی root ویرایش و کانتینر را بازسازی کنید. محتوای آن را در GitHub یا لاگ عمومی منتشر نکنید.

</div>

```bash
cd /opt/config-checker
nano .env
docker compose up -d --force-recreate
docker compose logs --tail=30
```

<div dir="rtl">

## نصب دستی موجود

اگر قبلاً Xray Checker را در مسیر قدیمی نصب کرده‌اید، نصب‌کننده را روی آن اجرا نکنید. برای تغییر فوتر، فایل CSS نمونه را در پوشه custom نصب موجود کپی کنید و قابلیت Custom Assets را در Compose فعال کنید (راهنمای انگلیسی پایین). تغییر ظاهر با CSS انجام می‌شود؛ سورس هسته تغییر نمی‌کند. کلاس فوتر بسته به نسخه ممکن است تغییر کند؛ بعد از نصب یا آپدیت در مرورگر کنترل کنید.

## امنیت و مجوز

حالت Host Network به‌صورت پیش‌فرض فعال است، چون در محیط موردنظر مشکل ارتباط Docker با CDN را برطرف کرد. داشبورد روی localhost گوش می‌دهد و Nginx دسترسی HTTPS را فراهم می‌کند. API و Metrics باید همچنان با احراز هویت محافظت شوند. پورت‌های SOCKS داخلی باید فقط روی loopback باشند؛ پس از نصب با ss بررسی کنید. استفاده از Host Network روی سرور مشترک مستلزم توجه به تداخل پورت‌ها و کاهش جداسازی شبکه است.

پروژه اصلی با مجوز AGPL-3.0 منتشر شده و نام و حقوق توسعه‌دهندگان آن محفوظ است. این نصب‌کننده از ایمیج رسمی استفاده می‌کند و تنها استایل جداگانه اضافه می‌کند. لینک سورس پروژه در README و مسیر /source باقی می‌ماند. اگر سورس اصلی را تغییر دادید، الزامات مجوز و ارائه سورس نسخه تغییر یافته را رعایت کنید.

</div>

---

## English

An interactive deployment helper for the official Xray Checker Docker image. Defaults: host networking, loopback-only metrics listener (2112), status checks using Cloudflare's 204 endpoint every 60 seconds, 10-second timeout, subscription refresh every 300 seconds, protected metrics, HTTPS through Nginx. No subscription or credential is embedded in this repository.

### Publish and install

Upload `install.sh`, `README.md`, and `footer-hide.css` to a new public repository. Replace OWNER and REPO with its actual path. Review the script before running as root.

```bash
curl -fsSL https://raw.githubusercontent.com/OWNER/REPO/main/install.sh -o install.sh
bash -n install.sh
bash install.sh
```

### Existing manual deployment: footer only

In `/opt/xray-checker`, create `custom/`, put `footer-hide.css` in `custom/custom.css`, and add the following under the existing service (merge with any existing volumes and environment keys):

```yaml
    volumes:
      - ./custom:/app/custom:ro
    environment:
      WEB_CUSTOM_ASSETS_PATH: "/app/custom"
```

Keep all existing environment entries, network settings and credentials. Then run:

```bash
cd /opt/xray-checker
docker compose up -d --force-recreate
```

This CSS targets common footer selectors; confirm the actual DOM in your version. To restore, remove the custom CSS or set it to an empty file, then restart. For a custom label use `--brand` on managed installations, or edit the existing CSS yourself.

### Recovery and verification

If issuance fails, the HTTP site intentionally serves only ACME challenges, not the dashboard. Fix DNS and TCP/80, then rerun `bash install.sh --ssl`. For unrelated partial-install failures, inspect the reported error and local files rather than deleting the installation blindly. Existing services are not deliberately removed. If you have an active server_names_hash_bucket_size directive smaller than needed, adjust it in your existing nginx configuration; the installer does not overwrite that directive.

```bash
curl -fsS http://127.0.0.1:2112/health
ss -lntup
nginx -t
certbot renew --dry-run
```

With host networking, ensure checker-owned SOCKS and HTTP listeners bind to loopback only; do not expose them through firewall or cloud security groups. Do not share full logs containing subscription links. Upstream image updates can change behavior or selectors; test in staging before upgrading production.

Upstream: [kutovoys/xray-checker](https://github.com/kutovoys/xray-checker) · [AGPL-3.0 license](https://github.com/kutovoys/xray-checker/blob/main/LICENSE) · [Customization documentation](https://xray-checker.kutovoy.dev/configuration/web-customization/).
