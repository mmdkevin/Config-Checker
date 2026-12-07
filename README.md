<div align="center">

# Config-Checker

**مانیتورینگ کانفیگ‌ها و نمایش وضعیت سرورها**

**Self-hosted VPN Configuration Monitoring**

![Ubuntu / Debian](https://img.shields.io/badge/OS-Ubuntu%20%2F%20Debian-E95420?style=flat-square&logo=ubuntu&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=flat-square&logo=docker&logoColor=white)
![HTTPS](https://img.shields.io/badge/HTTPS-Let%27s%20Encrypt-20944B?style=flat-square)
![Languages](https://img.shields.io/badge/Language-FA%20%2F%20EN-64748B?style=flat-square)

[راهنمای فارسی](#fa) · [English Guide](#en)

</div>

<a id="fa"></a>
<div dir="rtl" align="right">

<h2 dir="rtl" align="right">معرفی</h2>

<p dir="rtl" align="right">این اسکریپت برای راه‌اندازی خودکار یک داشبورد تحت وب جهت بررسی وضعیت کانفیگ‌های ⁦VPN⁩ طراحی شده است. با وارد کردن لینک اشتراک، می‌توانید وضعیت آنلاین یا آفلاین بودن کانفیگ‌ها و تأخیر اتصال آن‌ها را در یک صفحه مشاهده کنید.</p>

<p dir="rtl" align="right">تمام مراحل نصب و تنظیم دامنه به‌صورت خودکار انجام می‌شوند و پس از نصب، مدیریت سرویس از طریق یک منوی ساده امکان‌پذیر است.</p>

<blockquote dir="rtl"><p dir="rtl" align="right">نتیجه بررسی‌ها مربوط به مسیر شبکه سرور مانیتورینگ است و ممکن است با وضعیت اتصال کاربران در شبکه‌های دیگر متفاوت باشد.</p></blockquote>

<h2 dir="rtl" align="right">امکانات</h2>

<ul dir="rtl">
  <li dir="rtl" align="right">نصب خودکار ⁦Docker⁩، ⁦Docker Compose⁩، ⁦Nginx⁩ و ⁦Certbot⁩ در صورت نیاز</li>
  <li dir="rtl" align="right">اتصال دامنه، دریافت گواهی رایگان ⁦SSL⁩ و تنظیم تمدید آن</li>
  <li dir="rtl" align="right">دریافت کانفیگ‌ها از یک لینک سابسکریپشن و بروزرسانی دوره‌ای اشتراک</li>
  <li dir="rtl" align="right">نمایش وضعیت آنلاین و آفلاین، تأخیر اتصال و آمار کلی سرورها</li>
  <li dir="rtl" align="right">جستجو، فیلتر و مرتب‌سازی کانفیگ‌ها در داشبورد</li>
  <li dir="rtl" align="right">رابط فارسی و انگلیسی با دکمه تغییر زبان و حالت روشن و تاریک</li>
  <li dir="rtl" align="right">انتخاب دسترسی عمومی یا خصوصی، همراه با محافظت از بخش ⁦Metrics⁩</li>
  <li dir="rtl" align="right">امکان تغییر عنوان داشبورد، فوتر و تم پیش‌فرض</li>
  <li dir="rtl" align="right">منوی مدیریتی برای تغییر تنظیمات، راه‌اندازی مجدد، مشاهده لاگ و حذف سرویس</li>
  <li dir="rtl" align="right">استفاده از ⁦Host Network⁩ در نصب جدید برای سازگاری بهتر با مسیرهای شبکه و کانفیگ‌های پشت ⁦CDN⁩</li>
</ul>

<a id="preview"></a>

<h2 dir="rtl" align="right">نمای داشبورد</h2>

<p dir="rtl" align="right">نمونه‌ای از داشبورد در حال اجرا؛ همه کانفیگ‌ها، وضعیت اتصال و تأخیر آن‌ها در یک صفحه نمایش داده می‌شوند.</p>

</div>

<p align="center">
  <img src="assets/dashboard.webp" alt="Config-Checker dashboard — server status and latency" width="100%">
</p>

<div dir="rtl" align="right">

<h2 dir="rtl" align="right">پیش‌نیازها</h2>

<ul dir="rtl">
  <li dir="rtl" align="right">یک ⁦VPS⁩ با سیستم‌عامل ⁦Ubuntu⁩ یا ⁦Debian⁩ و دسترسی ⁦root⁩</li>
  <li dir="rtl" align="right">یک دامنه یا زیردامنه که به ⁦IP⁩ عمومی ⁦VPS⁩ اشاره کند</li>
  <li dir="rtl" align="right">یک لینک سابسکریپشن معتبر و قابل دسترسی از سرور</li>
  <li dir="rtl" align="right">دسترسی اینترنتی سرور برای دانلود پیش‌نیازها، دریافت اشتراک و انجام تست‌ها</li>
  <li dir="rtl" align="right">دسترسی ورودی به پورت‌های ⁦TCP⁩ شماره ۸۰ و ۴۴۳ برای وب و صدور ⁦SSL⁩؛ پورت ۲۱۱۲ نیز نباید قبلاً اشغال شده باشد</li>
</ul>

<p dir="rtl" align="right">پیش از نصب، در پنل ⁦DNS⁩ یک رکورد نوع ⁦A⁩ بسازید و آن را به ⁦IPv4⁩ سرور وصل کنید. برای مثال:</p>

</div>

<div dir="ltr">

| Type | Name | Value |
| :--- | :--- | :--- |
| A | status | YOUR_VPS_IPV4 |

</div>

<div dir="rtl" align="right">

<p dir="rtl" align="right">در این مثال، آدرس داشبورد <code>⁦status.example.com⁩</code> خواهد بود. هنگام صدور ⁦SSL⁩ باید دامنه از اینترنت به سرور برسد. اگر از ⁦CDN⁩ استفاده می‌کنید، مطمئن شوید درخواست‌های اعتبارسنجی گواهی به سرور منتقل می‌شوند.</p>

<h2 dir="rtl" align="right">نصب سریع</h2>

<p dir="rtl" align="right">ابتدا با کاربر ⁦root⁩ از طریق ⁦SSH⁩ وارد ⁦VPS⁩ شوید. اگر ابزار ⁦curl⁩ نصب نیست، ابتدا دستور زیر را اجرا کنید:</p>

</div>

```bash
apt-get update && apt-get install -y curl ca-certificates
```

<div dir="rtl" align="right">

<p dir="rtl" align="right">سپس دستور نصب را اجرا کنید:</p>

</div>

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
```

<div dir="rtl" align="right">

<p dir="rtl" align="right">پس از نمایش منو، گزینه <strong>⁦1⁩) ⁦Install⁩</strong> را انتخاب کنید. اسکریپت اطلاعات زیر را از شما می‌پرسد:</p>

<table>
  <thead>
    <tr><th dir="rtl" align="right">سؤال هنگام نصب</th><th dir="rtl" align="right">توضیح</th></tr>
  </thead>
  <tbody>
    <tr><td dir="ltr" align="left">⁦Dashboard domain⁩</td><td dir="rtl" align="right">دامنه یا زیردامنه؛ بدون پیشوند ⁦HTTPS⁩ و بدون مسیر اضافی</td></tr>
    <tr><td dir="ltr" align="left">⁦Subscription URL⁩</td><td dir="rtl" align="right">لینک کامل سابسکریپشن؛ هنگام تایپ نمایش داده نمی‌شود</td></tr>
    <tr><td dir="ltr" align="left">⁦Metrics password⁩</td><td dir="rtl" align="right">رمز دلخواه با حداقل ۱۲ کاراکتر؛ برای ساخت رمز تصادفی ⁦Enter⁩ بزنید. از کوتیشن تکی و بک‌اسلش استفاده نکنید.</td></tr>
    <tr><td dir="ltr" align="left">⁦Email for Let⁩’⁦s Encrypt⁩</td><td dir="rtl" align="right">ایمیل برای ثبت گواهی ⁦SSL⁩</td></tr>
    <tr><td dir="ltr" align="left">⁦Public dashboard without login?⁩</td><td dir="rtl" align="right">گزینه ⁦y⁩ برای داشبورد عمومی و ⁦n⁩ برای داشبورد خصوصی؛ پیش‌فرض ⁦y⁩ است</td></tr>
  </tbody>
</table>

<p dir="rtl" align="right">پس از وارد کردن اطلاعات، اسکریپت مراحل نصب، اجرای سرویس، تنظیم ⁦Nginx⁩، دریافت ⁦SSL⁩ و بررسی سلامت را انجام می‌دهد. اگر نصب موفق باشد، آدرس داشبورد در انتها نمایش داده می‌شود.</p>

</div>

```text
https://status.example.com
```

<div dir="rtl" align="right">

<p dir="rtl" align="right">نام کاربری اولیه <code>⁦admin⁩</code> است. در حالت خصوصی، برای ورود به داشبورد به نام کاربری و رمز تعیین‌شده نیاز دارید. در حالت عمومی، کاربران می‌توانند صفحه وضعیت را بدون ورود ببینند، اما ⁦Metrics⁩ همچنان محافظت می‌شود. رمز تولیدشده در فایل تنظیمات خصوصی سرور ذخیره می‌شود و در ترمینال چاپ نمی‌شود.</p>

<h2 dir="rtl" align="right">مدیریت سرویس</h2>

<p dir="rtl" align="right">پس از نصب، برای ورود مجدد به منو نیازی به اجرای لینک گیت‌هاب نیست. کافی است دستور زیر را با دسترسی ⁦root⁩ اجرا کنید:</p>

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

<h3 dir="rtl" align="right">منوی مدیریت</h3>

<table>
  <thead>
    <tr><th dir="rtl" align="right">بخش</th><th dir="rtl" align="right">کاربرد</th></tr>
  </thead>
  <tbody>
    <tr><td dir="ltr" align="left">⁦Install⁩</td><td dir="rtl" align="right">نصب اولیه سرویس</td></tr>
    <tr><td dir="ltr" align="left">⁦Uninstall⁩</td><td dir="rtl" align="right">حذف سرویس و تنظیمات اختصاصی آن با تأیید کاربر</td></tr>
    <tr><td dir="ltr" align="left">⁦Manage → Subscription⁩</td><td dir="rtl" align="right">تغییر لینک اشتراک و فاصله بروزرسانی آن</td></tr>
    <tr><td dir="ltr" align="left">⁦Manage → Dashboard⁩</td><td dir="rtl" align="right">تغییر نام کاربری، رمز و دسترسی عمومی یا خصوصی</td></tr>
    <tr><td dir="ltr" align="left">⁦Manage → SSL⁩ &⁦amp; Domain⁩</td><td dir="rtl" align="right">تغییر دامنه یا تلاش مجدد برای دریافت ⁦SSL⁩</td></tr>
    <tr><td dir="ltr" align="left">⁦Manage → Restart⁩</td><td dir="rtl" align="right">راه‌اندازی مجدد سرویس</td></tr>
    <tr><td dir="ltr" align="left">⁦Manage → Logs⁩</td><td dir="rtl" align="right">مشاهده ۱۰۰ خط آخر لاگ</td></tr>
    <tr><td dir="ltr" align="left">⁦Monitoring⁩</td><td dir="rtl" align="right">تغییر فاصله زمانی بررسی و روش تست کانفیگ‌ها</td></tr>
    <tr><td dir="ltr" align="left">⁦Appearance⁩</td><td dir="rtl" align="right">تغییر عنوان، فوتر و تم پیش‌فرض داشبورد</td></tr>
  </tbody>
</table>

<p dir="rtl" align="right">در زیرمنوها با ⁦Enter⁩ به منوی قبلی برمی‌گردید. در پرسش‌های مربوط به ویرایش تنظیمات نیز ورودی خالی به معنی انصراف است؛ مقادیر بدون تغییر نباید باعث ذخیره مجدد یا راه‌اندازی مجدد کانتینر شوند.</p>

<h3 dir="rtl" align="right">تنظیمات مانیتورینگ</h3>

<table>
  <thead>
    <tr><th dir="rtl" align="right">گزینه</th><th dir="rtl" align="right">مقدار پیش‌فرض</th></tr>
  </thead>
  <tbody>
    <tr><td dir="ltr" align="left">⁦Check Interval⁩</td><td dir="rtl" align="right">۶۰ ثانیه؛ فاصله بررسی اتصال کانفیگ‌ها</td></tr>
    <tr><td dir="ltr" align="left">⁦Refresh Interval⁩</td><td dir="rtl" align="right">۳۰۰ ثانیه؛ فاصله دریافت مجدد اشتراک</td></tr>
    <tr><td dir="ltr" align="left">⁦Check Method⁩</td><td dir="ltr" align="left">⁦status⁩</td></tr>
    <tr><td dir="ltr" align="left">⁦Timeout⁩</td><td dir="rtl" align="right">۱۰ ثانیه؛ در این نسخه از منو قابل تغییر نیست</td></tr>
  </tbody>
</table>

<p dir="rtl" align="right">سه روش بررسی اتصال قابل انتخاب است:</p>

<ul dir="rtl">
  <li dir="rtl" align="right"><strong>⁦status⁩:</strong> ارسال درخواست ⁦HTTP⁩ از مسیر کانفیگ و بررسی پاسخ؛ گزینه پیش‌فرض برای مانیتورینگ معمولی.</li>
  <li dir="rtl" align="right"><strong>⁦ip⁩:</strong> بررسی ⁦IP⁩ خروجی اتصال.</li>
  <li dir="rtl" align="right"><strong>⁦download⁩:</strong> آزمایش اتصال با دانلود فایل؛ ممکن است مصرف ترافیک بیشتری داشته باشد.</li>
</ul>

<p dir="rtl" align="right">عدد تأخیر داشبورد حاصل تست اتصال از سرور مانیتورینگ است، نه پینگ ⁦ICMP⁩ مستقیم به ⁦IP⁩ سرور.</p>

<h3 dir="rtl" align="right">شخصی‌سازی داشبورد</h3>

<p dir="rtl" align="right">در منوی ⁦Appearance⁩ می‌توانید عنوان، متن فوتر و تم پیش‌فرض را تغییر دهید. فوتر در نصب جدید به‌صورت پیش‌فرض مخفی است و در صورت نیاز می‌توانید متن دلخواه خود را قرار دهید. تم انتخابی قبلی کاربر در مرورگر ممکن است بر تم پیش‌فرض اولویت داشته باشد. زبان داشبورد نیز با دکمه ⁦FA/EN⁩ در بالای صفحه تغییر می‌کند و انتخاب زبان در مرورگر ذخیره می‌شود.</p>

<h2 dir="rtl" align="right">بروزرسانی اسکریپت مدیریتی</h2>

<p dir="rtl" align="right">برای دریافت آخرین نسخه منتشرشده اسکریپت، همان دستور نصب را مجدداً اجرا کنید:</p>

</div>

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/mmdkevin/Config-Checker/main/install.sh)
```

<div dir="rtl" align="right">

<p dir="rtl" align="right">در نصب‌های مدیریت‌شده، اسکریپت نصب قبلی را تشخیص می‌دهد و در صورت نیاز و پس از تأیید شما، مهاجرت پشتیبانی‌شده را انجام می‌دهد. نیازی نیست ابتدا سرویس را حذف کنید یا دوباره گزینه ⁦Install⁩ را بزنید. این دستور لزوماً ایمیج ⁦Docker⁩ را بروزرسانی نمی‌کند؛ بهتر است پیش از تغییر نسخه از تنظیمات مهم خود نسخه پشتیبان تهیه کنید.</p>

<h2 dir="rtl" align="right">رفع مشکلات رایج</h2>

<p dir="rtl" align="right">اگر داشبورد باز نمی‌شود، ابتدا از منوی ⁦Manage → Logs⁩ استفاده کنید یا دستورات زیر را اجرا کنید:</p>

</div>

```bash
config-checker logs
curl -fsS http://127.0.0.1:2112/health
nginx -t
```

<div dir="rtl" align="right">

<p dir="rtl" align="right">پاسخ <code>⁦OK⁩</code> از مسیر ⁦health⁩ نشانه پاسخ‌گویی سرویس محلی است. اگر خطای دریافت اشتراک دارید، اعتبار لینک و دسترسی ⁦VPS⁩ به آن را بررسی کنید. اگر ⁦SSL⁩ صادر نشد، تنظیمات ⁦DNS⁩ و دسترسی پورت ۸۰ را بررسی کرده و از ⁦Manage → SSL⁩ &⁦amp; Domain → Issue SSL⁩ دوباره تلاش کنید. اگر کانفیگ در برنامه کاربر متصل است ولی در داشبورد آفلاین دیده می‌شود، مسیر شبکه و دسترسی سرور مانیتورینگ به مقصد را بررسی کنید.</p>

<h2 dir="rtl" align="right">حذف سرویس</h2>

</div>

```bash
config-checker uninstall
```

<div dir="rtl" align="right">

<p dir="rtl" align="right">یا گزینه ⁦Uninstall⁩ را از منوی اصلی انتخاب کنید. حذف نیازمند تأیید شماست و تنظیمات، اشتراک و کانتینر پروژه را حذف می‌کند. حذف گواهی ⁦SSL⁩ و ایمیج ⁦Docker⁩ جداگانه پرسیده می‌شود. ابزارهای مشترک سیستم مانند ⁦Docker⁩، ⁦Nginx⁩ و ⁦Certbot⁩ و رکورد ⁦DNS⁩ شما حذف نمی‌شوند.</p>

<blockquote dir="rtl"><p dir="rtl" align="right">اطلاعات محرمانه در <code>⁦/opt/config-checker/.env⁩</code> ذخیره می‌شوند. هنگام اشتراک‌گذاری لاگ‌ها، لینک اشتراک، توکن‌ها و رمز عبور را مخفی کنید.</p></blockquote>

</div>

---

<a id="en"></a>
<div dir="ltr" align="center">

# English Guide

[فارسی](#fa) · [Dashboard Preview](#preview)

</div>

## Overview

Config-Checker automates the setup of a self-hosted web dashboard for monitoring VPN configurations. Provide a subscription URL to view online/offline status and connection latency in one place.

Installation and domain setup are automated, and the service can be managed through a simple interactive menu.

> Results reflect the monitoring VPS's network path and may differ from users' connectivity on other networks.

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
