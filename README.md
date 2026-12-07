<div dir="rtl">

# Config-Checker v2.0

نصب و مدیریت خودکار داشبورد مانیتورینگ کانفیگ‌های VPN بر پایه [Xray Checker](https://github.com/kutovoys/xray-checker). منوی مدیریتی انگلیسی و داشبورد دو زبانه فارسی/انگلیسی.

## نصب و مدیریت

پیش‌نیاز: Ubuntu/Debian با systemd، دسترسی root، دامنه با DNS صحیح و دسترسی اینترنتی به پورت‌های 80 و 443. برای صدور اولیه SSL، مسیر HTTP چالش Let's Encrypt باید در دسترس باشد. ابتدا محتوای اسکریپت را بررسی کنید.

</div>

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
```

<div dir="rtl">

گزینه Install را انتخاب کنید. دامنه، سابسکریپشن، رمز، ایمیل SSL، نوع دسترسی و فوتر پرسیده می‌شوند. بعد از نصب، منو با دستور زیر باز می‌شود:

</div>

```bash
config-checker
```

<div dir="rtl">

## منو

</div>

```text
1) Install
2) Uninstall
3) Manage
   ├─ Subscription
   ├─ Dashboard
   ├─ SSL & Domain
   ├─ Restart
   ├─ Logs
   └─ Status
4) Settings
   ├─ Monitoring
   └─ Network Mode
5) Appearance
   ├─ Dashboard title
   ├─ Logo (PNG)
   ├─ Favicon (ICO)
   ├─ Footer
   ├─ Default color theme
   └─ Reset appearance
0) Exit
```

<div dir="rtl">

## مهاجرت از نسخه اول

نیازی به حذف نسخه قبلی نصب‌شده با همین اسکریپت نیست. دستور نصب مستقیم را اجرا کنید و پیام مهاجرت را تأیید کنید. نسخه دوم از تنظیمات قبلی در مسیر `/opt/config-checker` نسخه پشتیبان خصوصی تهیه می‌کند، فایل محیط، دامنه، گواهی SSL، شبکه و ایمیج موجود را حفظ می‌کند و قالب داشبورد را جایگزین می‌کند. مقادیر قابل مدیریت نسخه اول منتقل می‌شوند؛ تغییرات دستی خارج از ساختار استاندارد Compose ممکن است نیاز به ادغام دستی داشته باشند. اگر قالب سفارشی دیگری وجود داشته باشد، مهاجرت متوقف می‌شود. در صورت شکست تست سلامت یا احراز هویت Metrics، اسکریپت تلاش می‌کند تنظیمات قبلی را بازگرداند. مسیر پشتیبان در ترمینال نمایش داده می‌شود. آن را عمومی نکنید.

## داشبورد

دکمه FA/EN جهت صفحه و زبان برچسب‌های رابط را تغییر می‌دهد؛ انتخاب در مرورگر ذخیره می‌شود. نام کانفیگ‌ها از سابسکریپشن می‌آیند و ترجمه نمی‌شوند. قالب اختصاصی شامل جستجو، آمار آنلاین/آفلاین، پینگ، پوسته روشن/تاریک و تازه‌سازی دوره‌ای است. گزینه Appearance فوتر، عنوان، لوگوی PNG و favicon با فرمت ICO را مدیریت می‌کند. فایل لوگو یا favicon باید روی VPS باشد. تنظیمات ظاهری پیش‌فرض بر انتخاب ذخیره‌شده مرورگر اولویت ندارد.

## امنیت و حذف

سابسکریپشن و رمز در `.env` با دسترسی محدود root ذخیره می‌شوند. Host Network پیش‌فرض است و Metrics روی localhost قرار دارد؛ در Bridge فقط پورت 2112 روی loopback میزبان منتشر می‌شود. API و Metrics محافظت‌شده‌اند. روی میزبان مشترک، تداخل پورت‌ها و آدرس bind پورت‌های SOCKS داخلی را نیز بررسی کنید. لاگ‌ها ممکن است اطلاعات حساس داشته باشند.

Uninstall کانتینر، فایل‌ها و سایت Nginx مربوط به پروژه را حذف می‌کند. حذف گواهی، ایمیج و پشتیبان مهاجرت با تأیید جداگانه است؛ گواهی‌های دامنه‌های قبلی، سرویس‌های مشترک Docker/Nginx/Certbot و DNS عمداً حفظ می‌شوند. تنظیمات دامنه قبلی پس از تغییر موفق دامنه در صورت عدم استفاده می‌توانند جداگانه پاک شوند.

در صورت شکست صدور SSL بعد از ساخت سایت HTTP، از Manage → SSL & Domain → Issue / retry SSL استفاده کنید. اگر نصب پیش از ساخت سایت Nginx شکست خورد، ابتدا علت را بررسی کنید؛ برای نصب تازه پس از یک نصب ناقص می‌توانید از Uninstall استفاده کنید. گزینه Update در منو وجود ندارد. اسکریپت بدون مجوز، مخزن یا سرور دیگری را تغییر نمی‌دهد.

## مجوز و اعتبار

هسته رسمی Xray Checker تحت مجوز AGPL-3.0 است. این پروژه از ایمیج رسمی و قابلیت قالب سفارشی استفاده می‌کند و سورس هسته را تغییر نمی‌دهد. اعتبار و لینک سورس اصلی در این README و مسیر `/source` باقی می‌ماند. [Upstream source and license](https://github.com/kutovoys/xray-checker).

</div>

---

## English

Config-Checker v2.0 is a Bash deployment and management wrapper around the official Xray Checker image. It supports a single subscription, protected metrics, HTTPS through Nginx, host or bridge networking and a bilingual custom dashboard. The manager remains English; only the dashboard is bilingual.

### Install / open menu

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
config-checker
```

Run as root on Debian/Ubuntu with systemd. The domain must resolve to the VPS and ACME HTTP challenges must be reachable. For a standard v1 managed installation, confirm the migration prompt to preserve subscription, credentials, domain, TLS and image while replacing the dashboard template. Custom modifications outside the managed Compose layout require manual review. A root-only backup is retained under `/var/tmp/cc-v1-backup.*`. The installer does not manage DNS or firewall rules.

Direct commands: `config-checker install`, `config-checker uninstall`, `config-checker status`, `config-checker logs`, `config-checker restart`. Legacy `--brand` and `--ssl` flags are retained. No Update menu is included.

The FA/EN control stores language preference in browser local storage and switches RTL/LTR; node names remain unchanged. The new dashboard includes summary counts, search, latency, theme selection and 30-second refresh. Appearance accepts local PNG logos and ICO favicons (up to 2 MiB), custom title, theme defaults and original/custom/hidden footer.

Uninstall removes the managed container, site, local command and project files; certificate, unused image and recorded migration backup removal are optional. Shared packages and prior-domain certificates are not automatically deleted. Secrets and debug logs must not be shared. Check internal SOCKS bind addresses when using host networking. If certificate issuance fails, use the SSL retry option after fixing DNS/HTTP access.

Upstream: [kutovoys/xray-checker](https://github.com/kutovoys/xray-checker), AGPL-3.0. Custom dashboard built using the [documented template interface](https://xray-checker.kutovoy.dev/configuration/web-customization/); upstream source is unmodified.

### Validation scope

Bash syntax, generated host/bridge YAML, branding JavaScript syntax and Go template rendering with sample data were checked. Real Docker/Nginx/Certbot deployment and the actual upstream image have not been tested in this environment. Test on a staging VPS before production deployment.
