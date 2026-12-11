# دم‌چین (Damchin) — اپلیکیشن مدیریت کارهای روزانه ۱۰۰٪ آفلاین

پیاده‌سازی کامل و حرفه‌ای با **Flutter**، معماری **Feature-First Clean Architecture**، مدیریت وضعیت **Riverpod**، دیتابیس محلی **Drift (SQLite)**، **۲۵ وکتور SVG اختصاصی**، **۵ وزن رسمی فونت Vazirmatn**، **فایل صوتی لوپ باران آفلاین (`rain_loop.wav`)**، پشتیبانی کامل از **دو زبان (فارسی/تقویم شمسی و انگلیسی/تقویم میلادی)** و **دو تم (روشن دوگانه و تاریک کامل)**.

## محتویات بسته آماده
- `assets/fonts/`: ۵ وزن رسمی فونت `Vazirmatn` (`Regular`, `Medium`, `SemiBold`, `Bold`, `ExtraBold`) + لایسنس `OFL`
- `assets/vectors/`: تمام ۲۵ وکتور SVG اختصاصی اپلیکیشن (`01_*.svg` تا `25_*.svg`)
- `assets/audio/`: فایل صوتی لوپ بی‌درز صدای باران (`rain_loop.wav`) برای تایمر پومودورو
- `lib/`: کد کامل ۶ صفحه اصلی، شیت کار جدید، دیزاین سیستم، دیتابیس لوکال، داده‌های نمونه اولین اجرا، سرویس‌های آفلاین و مسیریابی `GoRouter`
- `platform_configs/`: تنظیمات آماده `AndroidManifest.xml`، `MainActivity.kt` و `Info.plist`
- `test/`: تست‌های خودکار واحد و ویجت
- `setup_damchin.bat` / `setup_damchin.sh`: اسکریپت راه‌اندازی سریع

## مراحل اجرا روی سیستم شما
1. فایل زیپ را استخراج کنید و در ترمینال وارد پوشه `damchin` شوید.
2. در ویندوز فایل `setup_damchin.bat` را اجرا کنید (یا در macOS/Linux دستور `bash setup_damchin.sh` را بزنید).
3. فایل‌های پوشه `platform_configs/` را در مسیرهای مربوطه در `android/` و `ios/` اعمال کنید (و در `android/app/build.gradle.kts` گزینه `isCoreLibraryDesugaringEnabled = true` را فعال نمایید).
4. تست‌ها و برنامه را اجرا کنید:
   ```bash
   flutter test
   flutter run
   ```
