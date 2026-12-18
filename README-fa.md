# ساخت و نصب اپ ترجمه زنده (بدون Mac)

## ۱) ساخت فایل IPA با GitHub
1. در github.com یک حساب بساز و یک repository جدید بساز (می‌تونه Private باشه).
2. کل محتوای این پوشه رو داخلش آپلود کن. پوشه `.github` حتماً باید با همون ساختار `.github/workflows/build.yml` آپلود بشه.
   اگه با کشیدن و رها کردن آپلود نشد: Add file ← Create new file، اسم فایل رو `.github/workflows/build.yml` بنویس و محتوا رو paste کن.
3. تب **Actions** ← **Build IPA** ← **Run workflow**.
4. بعد از ۳ تا ۸ دقیقه، روی اجرای تموم‌شده کلیک کن و پایین صفحه، **LiveTranslate-ipa** رو دانلود کن (zip هست؛ داخلش `LiveTranslate.ipa`).
5. اگه Build خطا داد، متن خطا (قسمت قرمز) رو برای من بفرست.

## ۲) نصب روی آیفون (از ویندوز)
1. iTunes نسخه سایت اپل رو نصب کن (نه نسخه Microsoft Store)، و Sideloadly رو از sideloadly.io بگیر.
2. آیفون رو با کابل وصل کن و Trust بزن.
3. فایل IPA رو داخل Sideloadly بکش، Apple ID خودت رو بزن و Start کن.
4. روی گوشی: Settings ← Privacy & Security ← Developer Mode رو روشن کن (ریستارت می‌خواد).
5. Settings ← General ← VPN & Device Management ← اپ‌آیدی خودت ← Trust.
6. با Apple ID رایگان هر ۷ روز باید دوباره نصبش کنی.

## ۳) استفاده
- تماس رو روی اسپیکر بذار، اپ رو باز کن و «شروع ترجمه زنده» رو بزن.
- ترجمه آنلاینه؛ گوشی باید اینترنت داشته باشه (اگه ترجمه‌ی گوگل فیلتره، VPN گوشی رو روشن کن).
