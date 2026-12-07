<div dir="rtl">

# Config-Checker v2.1

نصب و مدیریت خودکار [Xray Checker](https://github.com/kutovoys/xray-checker) با قالب اصلی داشبورد، پشتیبانی از زبان فارسی و انگلیسی، گواهی SSL و منوی مدیریتی ساده.

## نصب و مدیریت

پیش‌نیاز: Ubuntu/Debian با systemd، دسترسی root، دامنه با DNS صحیح، دسترسی اینترنتی و باز بودن پورت‌های 80 و 443. ابتدا محتوای اسکریپت را بررسی کنید.

</div>

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
```

<div dir="rtl">

برای نصب جدید گزینه Install را انتخاب کنید. دامنه، لینک اشتراک، رمز، ایمیل SSL، نوع دسترسی و فوتر پرسیده می‌شوند. بعد از نصب با دستور زیر منو باز می‌شود:

</div>

```bash
config-checker
```

## Management menu

```text
1) Install
2) Uninstall
3) Manage
   ├─ Subscription
   │  ├─ Change Subscription
   │  └─ Refresh Interval
   ├─ Dashboard
   │  ├─ Change Username
   │  ├─ Change Password
   │  └─ Public / Private
   ├─ SSL & Domain
   │  ├─ Change Domain
   │  └─ Issue SSL
   ├─ Restart
   └─ Logs
4) Monitoring
   ├─ Check Interval
   └─ Check Method
5) Appearance
   ├─ Dashboard Title
   ├─ Footer Settings
   └─ Default Theme
0) Exit
```

<div dir="rtl">

## مهاجرت از نسخه‌های قبلی

اگر نسخه قبلی همین اسکریپت نصب است، فایل جدید `install.sh` را در مخزن جایگزین کنید و دستور نصب تک‌خطی بالا را اجرا کنید. پیام بازگرداندن ظاهر اصلی را تأیید کنید. نیازی به Uninstall نیست. اسکریپت تنظیمات، دامنه، SSL و ایمیج موجود را نگه می‌دارد؛ فایل‌های فعلی در پوشه خصوصی `/var/tmp/cc-native-backup.*` پشتیبان‌گیری می‌شوند. قالب بازطراحی‌شده قبلی از مسیر `custom/index.html` حذف می‌شود و در صورت شکست بررسی‌ها، اسکریپت تلاش می‌کند تنظیمات قبلی را بازگرداند. قالب HTML ناشناس بازنویسی نمی‌شود. سفارشی‌سازی‌های خارج از ساختار استاندارد ممکن است نیاز به بررسی دستی داشته باشند.

## زبان و ظاهر داشبورد

قالب پیش‌فرض خود ایمیج Xray Checker نمایش داده می‌شود. هیچ قالب HTML جدیدی جایگزین آن نمی‌شود. Nginx فقط دو فایل JavaScript محلی را به صفحه اضافه می‌کند؛ فایل زبان، دکمه FA/EN را کنار کنترل‌های بالای صفحه قرار می‌دهد و برچسب‌های شناخته‌شده را ترجمه می‌کند. ترتیب کارت‌ها، استایل‌ها و قابلیت‌های اصلی تغییر نمی‌کنند. جهت کلی چیدمان حفظ می‌شود و متن فارسی به‌صورت طبیعی راست‌به‌چپ نمایش داده می‌شود. انتخاب زبان در مرورگر ذخیره می‌شود. نام کانفیگ‌ها ترجمه نمی‌شود. گزینه‌های ظاهر فقط عنوان، فوتر و پوسته پیش‌فرض را تغییر می‌دهند. پوسته پیش‌فرض برای مرورگر بدون انتخاب قبلی در نظر گرفته شده و به رفتار کنترل پوسته نسخه اصلی وابسته است. در حالت معمول، نام پروژه و لینک سورس اصلی در این README و مسیر `/source` باقی می‌مانند.

## شبکه و امنیت

نصب جدید با Host Network انجام می‌شود تا مشکل دسترسی CDN در شبکه Bridge تکرار نشود. حالت شبکه نصب موجود در مهاجرت حفظ می‌شود. Metrics روی localhost قرار دارد و با رمز محافظت می‌شود. سابسکریپشن و رمز در `.env` با دسترسی محدود root ذخیره می‌شوند. روی میزبان مشترک، تداخل پورت‌ها و آدرس bind پورت‌های SOCKS داخلی را نیز بررسی کنید. لاگ‌ها و پشتیبان‌ها ممکن است اطلاعات حساس داشته باشند. گزینه Uninstall فقط سرویس مدیریت‌شده، سایت Nginx، فایل‌های پروژه و دستور محلی را حذف می‌کند؛ حذف گواهی، ایمیج و پشتیبان‌ها تأیید جداگانه دارد و سرویس‌های مشترک یا DNS حذف نمی‌شوند. تمدید SSL از طریق Certbot انجام می‌شود.

در صورت مشکل SSL، DNS و دسترسی پورت 80 را بررسی کنید و از Manage → SSL & Domain → Issue SSL استفاده کنید. در نسخه جدید بررسی تزریق JavaScript و دسترسی به فایل‌های آن به تست‌های نصب اضافه شده است.

## محدوده تست

سینتکس Bash، JavaScript و Python، اعتبارسنجی تنظیمات Nginx و تغییر زبان در یک صفحه آزمایشی Chromium بررسی شده‌اند. نسخه دقیق قالب بالادستی در این محیط قابل دریافت نبود؛ کامل بودن ترجمه تمام برچسب‌های نسخه واقعی و رفتار پوسته اصلی هنوز باید روی VPS آزمایشی تأیید شوند. اجرای Docker و صدور SSL واقعی در این محیط انجام نشده است.

</div>

---

## English

A compact English-language management script for the official Xray Checker Docker image, with the original dashboard retained and an additive Persian/English language control.

### Install / open manager

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
config-checker
```

Run as root on Debian/Ubuntu with systemd. The domain must resolve to the VPS and HTTP ACME challenges must be reachable. For an existing managed v1 or v2 installation, run the remote script and confirm migration. It backs up configuration and the previous template, restores the embedded upstream UI, preserves credentials, domain, TLS and image, and attempts rollback if checks fail. No uninstall or image upgrade is required.

The manager exposes only the options listed above. A single subscription is supported. New installs use host networking with loopback metrics binding; existing network configuration is preserved. TLS renewal is automatic through Certbot. Direct commands: `config-checker install`, `config-checker uninstall`, `config-checker restart`, `config-checker logs`. Legacy `--brand` and `--ssl` remain shortcuts for the approved actions.

The upstream embedded HTML, CSS and application logic remain in place. Nginx inserts two local JavaScript assets into the native HTML head. Localization translates recognized UI text and stores the language preference without changing the native grid or replacing the page. Custom title, footer and default theme are optional. Theme defaults rely on the upstream theme preference mechanism. Unrecognized or version-specific labels may remain English. Real-image/browser verification is still required; Bash/JS/Python syntax, Nginx config and a Chromium DOM fixture were tested. Browser storage was simulated in the fixture because navigation is restricted in this environment.

Upstream: [kutovoys/xray-checker](https://github.com/kutovoys/xray-checker) (AGPL-3.0). The engine and embedded template are not modified; this wrapper adds external localization and management. Original source is also linked at `/source` on the deployed site.
