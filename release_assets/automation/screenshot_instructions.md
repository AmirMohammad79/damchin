# راهنمای خودکارسازی و ثبت اسکرین‌شات‌های کافه بازار (دم‌چین)

## ۱. پیش‌نیازها
- شبیه‌ساز اندروید یا گوشی متصل از طریق ADB (`Pixel_8_Pro_API_35` یا هر دستگاه Android 13+)
- Flutter SDK نصب‌شده روی سیستم (`flutter` در `PATH`)
- نقطه ورود ایزوله دمو: `lib/main_demo.dart` + `lib/core/demo/damchin_demo_seed.dart` (کاملاً جدا از `lib/main.dart`)

## ۲. تنظیم استاندارد نمایشگر و نوار وضعیت (`1080 × 2400`)
```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"

# تنظیم رزولوشن و چگالی استاندارد
& $adb shell wm size 1080x2400
& $adb shell wm density 420

# یکسان‌سازی ساعت، باتری و حذف آیکون‌های مزاحم Status Bar
& $adb shell settings put global sysui_demo_allowed 1
& $adb shell am broadcast -a com.android.systemui.demo -e command enter
& $adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 1730
& $adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 92 -e plugged false
& $adb shell am broadcast -a com.android.systemui.demo -e command network -e wifi show -e level 4
& $adb shell am broadcast -a com.android.systemui.demo -e command notifications -e visible false
```

## ۳. ساخت و نصب محیط دمو (بدون Debug Banner و بدون دستکاری نسخه Release)
```powershell
flutter build apk --profile -t lib/main_demo.dart --suppress-analytics
& $adb uninstall com.mobinmehrtech.damchin
& $adb install build\app\outputs\flutter-apk\app-profile.apk
& $adb shell am start -n com.mobinmehrtech.damchin/.MainActivity
```

## ۴. گرفتن اسکرین‌شات تمیز PNG
```powershell
& $adb shell screencap -p /sdcard/shot.png
& $adb pull /sdcard/shot.png release_assets/screenshots/original_png/01_today_dashboard.png
& $adb shell rm /sdcard/shot.png
```

## ۵. اسکرین‌شات گزارش PDF واقعی
فایل PDF تولیدشده توسط `HistoryPdfService` به `/sdcard/Download/` منتقل و از طریق اپلیکیشن `Files` (`com.google.android.documentsui`) در `PdfViewerActivity` باز و با `screencap` ثبت شد تا مجوز دسترسی خواندن (`FLAG_GRANT_READ_URI_PERMISSION`) به‌صورت استاندارد صادر شود.

## ۶. بازگردانی وضعیت شبیه‌ساز پس از اتمام کار
```powershell
& $adb shell am broadcast -a com.android.systemui.demo -e command exit
& $adb shell wm size reset
& $adb shell wm density reset
& $adb shell rm -f /sdcard/Download/damchin_demo_report.pdf
& $adb uninstall com.mobinmehrtech.damchin
```
