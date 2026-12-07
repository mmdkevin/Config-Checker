<div dir="rtl">

# Config-Checker v2.3.1

نصب و مدیریت خودکار [Xray Checker](https://github.com/kutovoys/xray-checker) با قالب اصلی داشبورد، پشتیبانی از زبان فارسی و انگلیسی، گواهی SSL و منوی مدیریتی ساده.

## نصب و مدیریت

پیش‌نیاز: Ubuntu/Debian با systemd، دسترسی root، دامنه با DNS صحیح، دسترسی اینترنتی و باز بودن پورت‌های 80 و 443. ابتدا محتوای اسکریپت را بررسی کنید.

</div>

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
```

<div dir="rtl">

برای نصب جدید گزینه Install را انتخاب کنید. دامنه، لینک اشتراک، رمز، ایمیل SSL، نوع دسترسی پرسیده می‌شوند. فوتر به‌صورت پیش‌فرض مخفی است و در نصب درباره آن سؤالی پرسیده نمی‌شود. بعد از نصب با دستور زیر منو باز می‌شود:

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

Press Enter to exit.
```

<div dir="rtl">

## مهاجرت از نسخه‌های قبلی

اگر نسخه قبلی همین اسکریپت نصب است، فایل جدید `install.sh` را در مخزن جایگزین کنید و دستور نصب تک‌خطی بالا را اجرا کنید. پیام اعمال اصلاحات v2.2 یا بازگرداندن ظاهر اصلی را تأیید کنید. برای مهاجرت از v2.1، فقط فایل‌های ظاهری و اسکریپت مدیریتی اصلاح می‌شوند و کانتینر بازسازی نمی‌شود؛ تنظیمات و SSL حفظ می‌شوند. نیازی به Uninstall نیست. اسکریپت تنظیمات، دامنه، SSL و ایمیج موجود را نگه می‌دارد؛ فایل‌های فعلی در پوشه خصوصی `/var/tmp/cc-native-backup.*` پشتیبان‌گیری می‌شوند. قالب بازطراحی‌شده قبلی از مسیر `custom/index.html` حذف می‌شود و در صورت شکست بررسی‌ها، اسکریپت تلاش می‌کند تنظیمات قبلی را بازگرداند. قالب HTML ناشناس بازنویسی نمی‌شود. سفارشی‌سازی‌های خارج از ساختار استاندارد ممکن است نیاز به بررسی دستی داشته باشند.

## تغییرات نسخه 2.3.1

- بررسی HTTPS پس از reload با حداکثر شش تلاش انجام می‌شود؛ پاسخ ناقص TLS یا محتوای نادرست پذیرفته نمی‌شود. در صورت شکست، آخرین خطا و مسیر فایل معیوب گزارش شده و بازگشت به تنظیمات قبلی انجام می‌شود.

- نسخه 2.3.1 روی نصب مدیریت‌شده v2.2، فایل‌های ظاهری و تزریق Nginx را بدون بازسازی کانتینر یا صدور مجدد SSL اصلاح می‌کند.
- نسخه فایل‌های JavaScript در URL درج می‌شود. قبل از ثبت موفقیت، محتوای فایل ارائه‌شده از طریق HTTPS محلی با فایل نصب‌شده مقایسه می‌شود.
- راهنمای Enter به شکل یک خط مستقل پایین منو نمایش داده می‌شود.
- در صورت نیاز، پس از بروزرسانی صفحه را با Ctrl+F5 تازه کنید.

- دکمه FA/EN در همان گروه کنترل Auto و تغییر تم قرار می‌گیرد.
- Enter در زیرمنوها بازگشت و در منوی اصلی خروج است.
- در فرم تغییر تنظیمات، ورودی خالی یا مقدار فعلی تغییری ایجاد نمی‌کند و ذخیره یا راه‌اندازی مجدد انجام نمی‌شود.
- خطاهای موقت بررسی سلامت هنگام شروع کانتینر چاپ نمی‌شوند. اگر سرویس آماده نشود، خطای نهایی و امکان بررسی لاگ باقی است.
- فوتر نصب جدید مخفی است. در منوی فوتر فقط Hide و Custom وجود دارد. فوتر سفارشی نصب قبلی حفظ می‌شود.
- تغییرات ظاهری از طریق فایل‌های bind-mounted اعمال می‌شوند و نیاز به بازسازی کانتینر ندارند.

## زبان و ظاهر داشبورد

قالب پیش‌فرض خود ایمیج Xray Checker نمایش داده می‌شود. هیچ قالب HTML جدیدی جایگزین آن نمی‌شود. Nginx فقط دو فایل JavaScript محلی را به صفحه اضافه می‌کند؛ فایل زبان، دکمه FA/EN را کنار کنترل‌های بالای صفحه قرار می‌دهد و برچسب‌های شناخته‌شده را ترجمه می‌کند. ترتیب کارت‌ها، استایل‌ها و قابلیت‌های اصلی تغییر نمی‌کنند. جهت کلی چیدمان حفظ می‌شود و متن فارسی به‌صورت طبیعی راست‌به‌چپ نمایش داده می‌شود. انتخاب زبان در مرورگر ذخیره می‌شود. نام کانفیگ‌ها ترجمه نمی‌شود. گزینه‌های ظاهر فقط عنوان، فوتر و پوسته پیش‌فرض را تغییر می‌دهند. پوسته پیش‌فرض برای مرورگر بدون انتخاب قبلی در نظر گرفته شده و به رفتار کنترل پوسته نسخه اصلی وابسته است. در حالت معمول، نام پروژه و لینک سورس اصلی در این README و مسیر `/source` باقی می‌مانند.

## شبکه و امنیت

نصب جدید با Host Network انجام می‌شود تا مشکل دسترسی CDN در شبکه Bridge تکرار نشود. حالت شبکه نصب موجود در مهاجرت حفظ می‌شود. Metrics روی localhost قرار دارد و با رمز محافظت می‌شود. سابسکریپشن و رمز در `.env` با دسترسی محدود root ذخیره می‌شوند. روی میزبان مشترک، تداخل پورت‌ها و آدرس bind پورت‌های SOCKS داخلی را نیز بررسی کنید. لاگ‌ها و پشتیبان‌ها ممکن است اطلاعات حساس داشته باشند. گزینه Uninstall فقط سرویس مدیریت‌شده، سایت Nginx، فایل‌های پروژه و دستور محلی را حذف می‌کند؛ حذف گواهی، ایمیج و پشتیبان‌ها تأیید جداگانه دارد و سرویس‌های مشترک یا DNS حذف نمی‌شوند. تمدید SSL از طریق Certbot انجام می‌شود.

در صورت مشکل SSL، DNS و دسترسی پورت 80 را بررسی کنید و از Manage → SSL & Domain → Issue SSL استفاده کنید. در نسخه جدید بررسی تزریق JavaScript و دسترسی به فایل‌های آن به تست‌های نصب اضافه شده است.

## محدوده تست

در v2.3.1 منطق تزریق Nginx برای فایل قدیمی و نصب جدید و تکرارپذیری آن بررسی شد. سینتکس Bash و JavaScript، تغییر زبان و فاصله دکمه‌ها روی نمونه HTML در Chromium و رفتار ورودی خالی، مقدار تکراری، بازگشت با Enter و بازسازی کانتینر با دستورات شبیه‌سازی‌شده بررسی شده‌اند. نسخه دقیق قالب بالادستی در این محیط قابل دریافت نبود؛ محل دکمه در داشبورد واقعی و اجرای Docker و SSL روی VPS هنوز نیاز به تأیید دارند.

</div>

---

## English

A compact English-language management script for the official Xray Checker Docker image, with the original dashboard retained and an additive Persian/English language control.

### Install / open manager

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
config-checker
```

Run as root on Debian/Ubuntu with systemd. The domain must resolve to the VPS and HTTP ACME challenges must be reachable. For an existing managed v1 or v2 installation, run the remote script and confirm migration. For v2.1, the v2.2 fixes update the bind-mounted assets and manager without recreating the container. It backs up configuration and the previous template, restores the embedded upstream UI, preserves credentials, domain, TLS and image, and attempts rollback if checks fail. No uninstall or image upgrade is required.

### v2.3.1 fixes

HTTPS validation after Nginx reload retries the full dashboard and both JavaScript assets up to six times. TLS certificate verification and exact asset checks remain enabled. Persistent failures still trigger rollback.

Existing managed v2.2 installations receive a web-assets-only migration with revisioned JavaScript URLs, a Nginx reload, and verification of the served content before marking the migration successful. No checker restart, subscription change, or certificate reissuance is required. Menu navigation hints appear as separate lines. Refresh the browser with Ctrl+F5 if necessary.

The language button is anchored beside the existing Auto/theme controls. Enter returns from submenus and exits the main menu. Empty or unchanged settings do not save or recreate the container. Temporary readiness errors are suppressed, while final failures remain visible. New installs hide the footer without asking; the only footer options are Hide and Custom. Existing custom footers are preserved. Appearance-only edits do not recreate the container.

The manager exposes only the options listed above. A single subscription is supported. New installs use host networking with loopback metrics binding; existing network configuration is preserved. TLS renewal is automatic through Certbot. Direct commands: `config-checker install`, `config-checker uninstall`, `config-checker restart`, `config-checker logs`. Legacy `--brand` and `--ssl` remain shortcuts for the approved actions.

The upstream embedded HTML, CSS and application logic remain in place. Nginx inserts two local JavaScript assets into the native HTML head. Localization translates recognized UI text and stores the language preference without changing the native grid or replacing the page. Custom title, footer and default theme are optional. Theme defaults rely on the upstream theme preference mechanism. Unrecognized or version-specific labels may remain English. The v2.3.1 Bash and JS syntax, revisioned Nginx injection on old/new configuration fixtures, and the previous v2.2, Chromium DOM fixture (including button spacing and language switching), and mocked manager actions were tested. Browser storage was simulated in the fixture. The real upstream dashboard and VPS Docker/SSL execution still require verification.

Upstream: [kutovoys/xray-checker](https://github.com/kutovoys/xray-checker) (AGPL-3.0). The engine and embedded template are not modified; this wrapper adds external localization and management. Original source is also linked at `/source` on the deployed site.
