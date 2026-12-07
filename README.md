<div align="center">

# Config-Checker

**مانیتورینگ کانفیگ‌ها و نمایش وضعیت سرورها | VPN Configuration Monitoring**

![Ubuntu / Debian](https://img.shields.io/badge/OS-Ubuntu%20%2F%20Debian-E95420?style=flat-square&logo=ubuntu&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=flat-square&logo=docker&logoColor=white)
![HTTPS](https://img.shields.io/badge/HTTPS-Let%27s%20Encrypt-20944B?style=flat-square)
![Languages](https://img.shields.io/badge/Language-FA%20%2F%20EN-64748B?style=flat-square)

[راهنمای فارسی](#fa) · [English Guide](#en)

</div>

<a id="fa"></a>
<div dir="rtl" align="right">

## معرفی

**Config-Checker** ابزاری برای راه‌اندازی یک داشبورد مانیتورینگ کانفیگ‌های VPN روی سرور شخصی است. کافی است یک لینک سابسکریپشن و یک دامنه داشته باشید؛ اسکریپت پیش‌نیازها را نصب می‌کند، کانفیگ‌ها را از اشتراک دریافت می‌کند و داشبورد را روی دامنه شما با HTTPS راه‌اندازی می‌کند.

این ابزار به‌صورت دوره‌ای اتصال کانفیگ‌ها را بررسی می‌کند و وضعیت آنلاین یا آفلاین، تأخیر هر اتصال و میانگین تأخیر را نمایش می‌دهد. برای مدیران سرویس VPN مناسب است که می‌خواهند وضعیت سرورهای خود را از یک محل بررسی کنند یا صفحه وضعیت در اختیار کاربرانشان قرار دهند.

> این پروژه برای مانیتورینگ است؛ سرور VPN، پنل فروش یا کانفیگ جدید ایجاد نمی‌کند. نتیجه تست نیز مربوط به مسیر شبکه سرور مانیتورینگ است و ممکن است با تجربه کاربران در شبکه‌های دیگر متفاوت باشد.

## امکانات

- نصب خودکار Docker، Docker Compose، Nginx و Certbot در صورت نیاز
- اتصال دامنه، دریافت گواهی رایگان SSL و تنظیم تمدید آن
- دریافت کانفیگ‌ها از یک لینک سابسکریپشن و بروزرسانی دوره‌ای اشتراک
- نمایش وضعیت آنلاین و آفلاین، تأخیر اتصال و آمار کلی سرورها
- جستجو، فیلتر و مرتب‌سازی کانفیگ‌ها در داشبورد
- رابط فارسی و انگلیسی با دکمه تغییر زبان و حالت روشن و تاریک
- انتخاب دسترسی عمومی یا خصوصی، همراه با محافظت از بخش Metrics
- امکان تغییر عنوان داشبورد، فوتر و تم پیش‌فرض
- منوی مدیریتی برای تغییر تنظیمات، راه‌اندازی مجدد، مشاهده لاگ و حذف سرویس
- استفاده از Host Network در نصب جدید برای سازگاری بهتر با مسیرهای شبکه و کانفیگ‌های پشت CDN

<a id="preview"></a>

## نمای داشبورد

نمونه‌ای از داشبورد در حال اجرا؛ همه کانفیگ‌ها، وضعیت اتصال و تأخیر آن‌ها در یک صفحه نمایش داده می‌شوند.

</div>

<p align="center">
  <img src="assets/dashboard.webp" alt="Config-Checker dashboard — server status and latency" width="100%">
</p>

<div dir="rtl" align="right">

## پیش‌نیازها

- یک VPS با سیستم‌عامل Ubuntu یا Debian و دسترسی root
- یک دامنه یا زیردامنه که به IP عمومی VPS اشاره کند
- یک لینک سابسکریپشن معتبر و قابل دسترسی از سرور
- دسترسی اینترنتی سرور برای دانلود پیش‌نیازها، دریافت اشتراک و انجام تست‌ها
- دسترسی ورودی به پورت‌های TCP شماره ۸۰ و ۴۴۳ برای وب و صدور SSL؛ پورت ۲۱۱۲ نیز نباید قبلاً اشغال شده باشد

پیش از نصب، در پنل DNS یک رکورد نوع A بسازید و آن را به IPv4 سرور وصل کنید. برای مثال:

</div>

<div dir="ltr">

| Type | Name | Value |
| :--- | :--- | :--- |
| A | status | YOUR_VPS_IPV4 |

</div>

<div dir="rtl" align="right">

در این مثال، آدرس داشبورد `status.example.com` خواهد بود. هنگام صدور SSL باید دامنه از اینترنت به سرور برسد. اگر از CDN استفاده می‌کنید، مطمئن شوید درخواست‌های اعتبارسنجی گواهی به سرور منتقل می‌شوند.

## نصب سریع

ابتدا با کاربر root از طریق SSH وارد VPS شوید. اگر ابزار curl نصب نیست، ابتدا دستور زیر را اجرا کنید:

</div>

```bash
apt-get update && apt-get install -y curl ca-certificates
```

<div dir="rtl" align="right">

سپس دستور نصب را اجرا کنید:

</div>

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
```

<div dir="rtl" align="right">

پس از نمایش منو، گزینه **1) Install** را انتخاب کنید. اسکریپت اطلاعات زیر را از شما می‌پرسد:

| سؤال هنگام نصب | توضیح |
| --- | --- |
| Dashboard domain | دامنه یا زیردامنه؛ بدون پیشوند HTTPS و بدون مسیر اضافی |
| Subscription URL | لینک کامل سابسکریپشن؛ هنگام تایپ نمایش داده نمی‌شود |
| Metrics password | رمز دلخواه با حداقل ۱۲ کاراکتر؛ برای ساخت رمز تصادفی Enter بزنید. از کوتیشن تکی و بک‌اسلش استفاده نکنید. |
| Email for Let’s Encrypt | ایمیل برای ثبت گواهی SSL |
| Public dashboard without login? | گزینه y برای داشبورد عمومی و n برای داشبورد خصوصی؛ پیش‌فرض y است |

پس از وارد کردن اطلاعات، اسکریپت مراحل نصب، اجرای سرویس، تنظیم Nginx، دریافت SSL و بررسی سلامت را انجام می‌دهد. اگر نصب موفق باشد، آدرس داشبورد در انتها نمایش داده می‌شود.

</div>

```text
https://status.example.com
```

<div dir="rtl" align="right">

نام کاربری اولیه `admin` است. در حالت خصوصی، برای ورود به داشبورد به نام کاربری و رمز تعیین‌شده نیاز دارید. در حالت عمومی، کاربران می‌توانند صفحه وضعیت را بدون ورود ببینند، اما Metrics همچنان محافظت می‌شود. رمز تولیدشده در فایل تنظیمات خصوصی سرور ذخیره می‌شود و در ترمینال چاپ نمی‌شود.

## مدیریت سرویس

پس از نصب، برای ورود مجدد به منو نیازی به اجرای لینک گیت‌هاب نیست. کافی است دستور زیر را با دسترسی root اجرا کنید:

</div>

```bash
config-checker
```

```text
1) Install
2) Uninstall
3) Manage
4) Monitoring
5) Appearance

Select an option (Enter to exit):
```

<div dir="rtl" align="right">

### منوی مدیریت

| بخش | کاربرد |
| --- | --- |
| Install | نصب اولیه سرویس |
| Uninstall | حذف سرویس و تنظیمات اختصاصی آن با تأیید کاربر |
| Manage → Subscription | تغییر لینک اشتراک و فاصله بروزرسانی آن |
| Manage → Dashboard | تغییر نام کاربری، رمز و دسترسی عمومی یا خصوصی |
| Manage → SSL & Domain | تغییر دامنه یا تلاش مجدد برای دریافت SSL |
| Manage → Restart | راه‌اندازی مجدد سرویس |
| Manage → Logs | مشاهده ۱۰۰ خط آخر لاگ |
| Monitoring | تغییر فاصله زمانی بررسی و روش تست کانفیگ‌ها |
| Appearance | تغییر عنوان، فوتر و تم پیش‌فرض داشبورد |

در زیرمنوها با Enter به منوی قبلی برمی‌گردید. در پرسش‌های مربوط به ویرایش تنظیمات نیز ورودی خالی به معنی انصراف است؛ مقادیر بدون تغییر نباید باعث ذخیره مجدد یا راه‌اندازی مجدد کانتینر شوند.

### تنظیمات مانیتورینگ

| گزینه | مقدار پیش‌فرض |
| --- | --- |
| Check Interval | ۶۰ ثانیه؛ فاصله بررسی اتصال کانفیگ‌ها |
| Refresh Interval | ۳۰۰ ثانیه؛ فاصله دریافت مجدد اشتراک |
| Check Method | status |
| Timeout | ۱۰ ثانیه؛ در این نسخه از منو قابل تغییر نیست |

سه روش بررسی اتصال قابل انتخاب است:

- **status:** ارسال درخواست HTTP از مسیر کانفیگ و بررسی پاسخ؛ گزینه پیش‌فرض برای مانیتورینگ معمولی.
- **ip:** بررسی IP خروجی اتصال.
- **download:** آزمایش اتصال با دانلود فایل؛ ممکن است مصرف ترافیک بیشتری داشته باشد.

عدد تأخیر داشبورد حاصل تست اتصال از سرور مانیتورینگ است، نه پینگ ICMP مستقیم به IP سرور.

### شخصی‌سازی داشبورد

در منوی Appearance می‌توانید عنوان، متن فوتر و تم پیش‌فرض را تغییر دهید. فوتر در نصب جدید به‌صورت پیش‌فرض مخفی است و در صورت نیاز می‌توانید متن دلخواه خود را قرار دهید. تم انتخابی قبلی کاربر در مرورگر ممکن است بر تم پیش‌فرض اولویت داشته باشد. زبان داشبورد نیز با دکمه FA/EN در بالای صفحه تغییر می‌کند و انتخاب زبان در مرورگر ذخیره می‌شود.

## بروزرسانی اسکریپت مدیریتی

برای دریافت آخرین نسخه منتشرشده اسکریپت، همان دستور نصب را مجدداً اجرا کنید:

</div>

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
```

<div dir="rtl" align="right">

در نصب‌های مدیریت‌شده، اسکریپت نصب قبلی را تشخیص می‌دهد و در صورت نیاز و پس از تأیید شما، مهاجرت پشتیبانی‌شده را انجام می‌دهد. نیازی نیست ابتدا سرویس را حذف کنید یا دوباره گزینه Install را بزنید. این دستور لزوماً ایمیج Docker را بروزرسانی نمی‌کند؛ بهتر است پیش از تغییر نسخه از تنظیمات مهم خود نسخه پشتیبان تهیه کنید.

## رفع مشکلات رایج

اگر داشبورد باز نمی‌شود، ابتدا از منوی Manage → Logs استفاده کنید یا دستورات زیر را اجرا کنید:

</div>

```bash
config-checker logs
curl -fsS http://127.0.0.1:2112/health
nginx -t
```

<div dir="rtl" align="right">

پاسخ `OK` از مسیر health نشانه پاسخ‌گویی سرویس محلی است. اگر خطای دریافت اشتراک دارید، اعتبار لینک و دسترسی VPS به آن را بررسی کنید. اگر SSL صادر نشد، تنظیمات DNS و دسترسی پورت ۸۰ را بررسی کرده و از Manage → SSL & Domain → Issue SSL دوباره تلاش کنید. اگر کانفیگ در برنامه کاربر متصل است ولی در داشبورد آفلاین دیده می‌شود، مسیر شبکه و دسترسی سرور مانیتورینگ به مقصد را بررسی کنید.

## حذف سرویس

</div>

```bash
config-checker uninstall
```

<div dir="rtl" align="right">

یا گزینه Uninstall را از منوی اصلی انتخاب کنید. حذف نیازمند تأیید شماست و تنظیمات، اشتراک و کانتینر پروژه را حذف می‌کند. حذف گواهی SSL و ایمیج Docker جداگانه پرسیده می‌شود. ابزارهای مشترک سیستم مانند Docker، Nginx و Certbot و رکورد DNS شما حذف نمی‌شوند.

> اطلاعات محرمانه در `/opt/config-checker/.env` ذخیره می‌شوند. هنگام اشتراک‌گذاری لاگ‌ها، لینک اشتراک، توکن‌ها و رمز عبور را مخفی کنید.

</div>

---

<a id="en"></a>
<div align="center">

# English Guide

[فارسی](#fa) · [Dashboard Preview](#preview)

</div>

## Overview

**Config-Checker** sets up a self-hosted dashboard for monitoring VPN configurations. Provide a subscription URL and a domain, and the installer sets up the required services, loads configurations from your subscription, and publishes the dashboard over HTTPS.

It periodically checks connectivity and displays online/offline status, per-configuration latency, and aggregate statistics. It is intended for VPN service operators who want a central monitoring page or a public status page for their users.

> This is a monitoring tool, not a VPN server or a subscription management panel. Results reflect the monitoring VPS's network path and may differ from users' actual connectivity.

## Features

- Automated setup of Docker, Docker Compose, Nginx, and Certbot as needed
- Domain configuration, Let's Encrypt HTTPS, and certificate renewal setup
- Automatic refresh of configurations from a single subscription URL
- Online/offline status, latency measurements, and dashboard statistics
- Search, filtering, and sorting
- Persian/English language switching and light/dark themes
- Public or private dashboard access with protected metrics
- Custom dashboard title, footer, and default theme
- Interactive management menu, restart, logs, and uninstallation
- Host networking for new installations to improve compatibility with network paths and CDN-backed configurations

## Requirements

- A VPS running Ubuntu or Debian with root access
- A domain or subdomain pointing to the VPS's public IP address
- A valid subscription URL reachable from the VPS
- Outbound internet connectivity for dependencies, subscription refreshes, and checks
- Inbound TCP ports 80 and 443; local port 2112 must be available

Create a DNS A record before installation:

| Type | Name | Value |
| --- | --- | --- |
| A | status | YOUR_VPS_IPV4 |

For example, the dashboard will be available at `status.example.com`. If using a CDN, ensure certificate validation requests can reach the VPS.

## Quick Start

Connect to the VPS via SSH as root. If curl is not installed, run:

```bash
apt-get update && apt-get install -y curl ca-certificates
```

Run the installer:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
```

Select **1) Install** and answer the prompts:

| Prompt | What to enter |
| --- | --- |
| Dashboard domain | Domain or subdomain only, without `https://` or a path |
| Subscription URL | Your full subscription URL (hidden input) |
| Metrics password | At least 12 characters, without single quotes or backslashes; press Enter to generate a password |
| Email for Let's Encrypt | Email address for the SSL certificate registration |
| Public dashboard without login? | `y` for public access or `n` for private access; default: `y` |

The installer sets up dependencies, starts the service, configures Nginx, obtains a certificate, and verifies the installation. On success, open the HTTPS address displayed in the terminal:

```text
https://status.example.com
```

The initial username is `admin`. Private dashboards require credentials; public dashboards can be viewed without a login while metrics remain protected. Generated passwords are stored in the private configuration file and are not printed to the terminal.

## Management

After installation, run the following command as root to open the management menu:

```bash
config-checker
```

```text
1) Install
2) Uninstall
3) Manage
4) Monitoring
5) Appearance

Select an option (Enter to exit):
```

| Menu | Purpose |
| --- | --- |
| Install | Initial installation |
| Uninstall | Remove the managed service and configuration after confirmation |
| Manage → Subscription | Change the subscription URL and refresh interval |
| Manage → Dashboard | Change credentials and public/private access |
| Manage → SSL & Domain | Change the domain or issue/retry SSL |
| Manage → Restart | Restart the service |
| Manage → Logs | View the last 100 log lines |
| Monitoring | Change the check interval and method |
| Appearance | Customize the dashboard title, footer, and default theme |

Press Enter to go back in submenus. Empty input cancels settings edits; unchanged values should not trigger unnecessary saves or container recreation.

### Monitoring Defaults

| Setting | Default |
| --- | --- |
| Check interval | 60 seconds |
| Subscription refresh interval | 300 seconds |
| Check method | `status` |
| Timeout | 10 seconds (not exposed in the menu) |

Available check methods:

- `status`: sends an HTTP request through the configuration and checks the response; default for routine monitoring.
- `ip`: checks the connection's outgoing IP address.
- `download`: tests connectivity by downloading a file; may consume more bandwidth.

Displayed latency is measured from the monitoring VPS through the configuration, rather than a direct ICMP ping to the server's IP.

### Dashboard Customization

Use **Appearance** to set the dashboard title, footer, and default theme. The footer is hidden by default for new installations, and custom text is optional. An existing browser theme preference may override the default. Use the FA/EN button at the top of the dashboard to switch languages; the language preference is stored in the browser.

## Updating the Management Script

To fetch the latest published management script, run the same installation command again:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
```

Existing managed installations are detected and supported migrations may be offered for confirmation. Do not uninstall or select Install again just to refresh the manager. This does not necessarily update the Docker image. Back up important settings before changing versions.

## Troubleshooting

If the dashboard is unavailable, check the last logs and local service health:

```bash
config-checker logs
curl -fsS http://127.0.0.1:2112/health
nginx -t
```

An `OK` health response indicates the local service is responding. If subscription fetching fails, verify the subscription URL and VPS connectivity. If certificate issuance fails, check DNS and inbound port 80, then retry using **Manage → SSL & Domain → Issue SSL**. If a configuration works on a client but appears offline in the dashboard, investigate the monitoring VPS's network path to the endpoint.

## Uninstall

```bash
config-checker uninstall
```

Alternatively, select **Uninstall** from the main menu. Removal requires confirmation and deletes the project's managed container and configuration. Certificate and Docker image removal are separately optional. Shared Docker, Nginx, Certbot packages, and DNS records are preserved.

> Credentials are stored in `/opt/config-checker/.env`. Redact subscription links, tokens, and passwords before sharing logs or configuration files.

---

<div align="center">

**Config-Checker** · Self-hosted configuration monitoring

</div>
