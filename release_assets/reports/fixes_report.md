# گزارش اصلاحات انجام‌شده در سورس‌کد و داده‌های نمایشی

تمام تغییرات زیر با حفظ هویت بصری فعلی (Dual-Tone S-Curve Wave، پالت رنگ، گرادینت‌ها و فونت Vazirmatn) و **بدون تغییر در تنظیمات امضا، Keystore، Application ID یا فایل‌های انتشار اصلی** اعمال شده‌اند.

---

## ۱. اصلاحات سورس‌کد اصلی (`lib/` و `test/`)

1. **`lib/core/widgets/damchin_dual_tone_scaffold.dart`**
   - تبدیل به `StatefulWidget` و افزودن `ScrollController` / listener برای تشخیص اسکرول (`offset > 12`) و نمایش محافظ مات بالای صفحه (Status Bar Shield) مطابق رنگ هدر تیره یا روشن تا محتوای اسکرول‌شده پشت ساعت و آیکون‌های سیستم نرود.
   - اعمال صریح `AnnotatedRegion<SystemUiOverlayStyle>` برای کنتراست صحیح آیکون‌های نوار وضعیت و شفافیت نوار ناوبری.
   - افزایش حداقل فضای امن پایین در صفحاتی که `bottomNavigationBar` ندارند (`math.max(bottomSafePadding, mediaPadding.bottom + 28.0)`).

2. **`lib/core/l10n/damchin_formatters.dart`**
   - افزودن متدهای `formatDurationReadable` و `formatDurationReadableByLocale` برای نمایش خوانای مدت‌زمان (مثل «۴ ساعت و ۳۵ دقیقه» و «۲۵ دقیقه» به‌جای «۴س ۳۵د» و «۲۵ د»).

3. **`lib/core/l10n/app_fa.arb` و `lib/core/l10n/app_en.arb`** (+ فایل‌های تولیدشده `app_localizations*.dart`)
   - به‌روزرسانی متن صفحه اول Onboarding فارسی (`onboarding1Title` و `onboarding1Desc`).
   - اصلاح الگوی زیرکار به `"{done} از {total} زیرکار"` (`subtasksProgress`).
   - اصلاح نمایش دقیقه کوتاه و متن تعویق (`durationMinutesShort` و `snoozePrefix`).
   - افزودن کلیدهای `statsCompletedOfTotal` (`"{done} از {total} کار"`) و `statsRatioShort` (`"{done} از {total}"`).

4. **`lib/features/onboarding/presentation/onboarding_screen.dart`**
   - بزرگ‌تر کردن محفظه وکتور در صفحات غیرفشرده (`0.41` ارتفاع، سقف `345px` و عرض `maxWidth: 365`) و بهبود تناسب موج میانی (`seamHeight * 0.58`).
   - افزایش کنتراست دکمه «رد کردن» (`pureWhite` با پس‌زمینه `0.14` و حاشیه `0.28`) و بزرگ‌تر و واضح‌تر کردن نشانگرهای صفحه.

5. **`lib/core/widgets/damchin_surfaces.dart`**
   - تنظیم `padding` افقی دکمه‌های `Damchin3DButton` روی `16` و پیچیدن لیبل با `FittedBox(fit: BoxFit.scaleDown)` برای جلوگیری از بریده‌شدن متن در عرض‌های محدود (مثل دیالوگ جزئیات کار).

6. **`lib/core/providers/damchin_providers.dart` و `lib/core/database/damchin_database.dart`**
   - هم‌گام‌سازی `weeklyFocusSessionsProvider` با `currentDayProvider`.
   - اتصال محاسبه `totalFocusMinutes` و `bySpaceMinutes` در `localVaultStatsProvider` به `allFocusSessionsProvider` (با حفظ نمودار ۷ روز اخیر روی پنجره ۷ روزه) برای انطباق کامل KPI با کل جلسات ثبت‌شده و PDF.
   - افزودن fallback خواندن `PRAGMA page_count;` × `PRAGMA page_size;` در `getDatabaseSizeBytes()` برای محاسبه دقیق حجم دیتابیس در فایل‌های نام‌گذاری‌شده (از جمله محیط تست/دمو).

7. **`lib/features/today/presentation/today_controller.dart` و `today_screen.dart`**
   - مرتب‌سازی قطعی کارهای هر گروه ساعتی بر اساس `startMinuteOfDay ?? alarmMinute ?? 24 * 60`.
   - افزودن `ShaderMask` محوشونده در انتهای نوار افقی روزها (`_DayHorizonStrip`) و اصلاح عرض دکمه‌های روزها.
   - تبدیل نوار «سه اولویت اصلی» (`_TopThreePrioritiesStrip`) به `Wrap` برای نمایش کامل هر سه اولویت بدون برش.
   - نمایش ساعت شروع در کارت کار (`textDirection: TextDirection.ltr`) و تثبیت جهت `ltr` برای زمان یادآور.

8. **`lib/features/calendar/presentation/calendar_screen.dart`**
   - اصلاح جهت دکمه‌های قبلی/بعدی تقویم در حالت RTL.
   - واکنش‌پذیر کردن عرض ستون ساعت‌ها متناسب با مقیاس فونت (`textScale`), نمایش با `TextDirection.ltr`, و افزودن ساعت شروع برنامه‌ریزی‌شده در `_HourlyScheduleBlock` + `bottomSafePadding: 124`.

9. **`lib/features/focus/presentation/focus_screen.dart`**
   - تثبیت `TextDirection.ltr` برای تایمر مرکزی `MM:SS`، جایگزینی فرمت خوانای فارسی در سوابق و جزئیات، و افزایش `bottomSafePadding` به `128`.

10. **`lib/features/spaces_habits/presentation/spaces_habits_screen.dart`**
    - محدودسازی عرض عنوان عادت‌ها به `230px` با حداکثر ۲ خط و ellipsis برای جلوگیری از تداخل با نشانگر Streak، بهبود کنتراست حروف روزهای آینده و تنظیم `bottomSafePadding` به `128`.

11. **`lib/features/today/presentation/stats_analytics_screen.dart`**
    - تراز کردن خطوط راهنمای افقی نمودار داشبورد (`top: 18, bottom: 26`) و افزودن خطوط راهنما به نمودار صفحه آمار تفصیلی.
    - استفاده از `DamchinFormatters.formatDurationReadable` در KPI زمان تمرکز، نمایش `"۸ از ۱۴ کار"` و `"۳ از ۵"` در آمارها و نمودار فضایی.

12. **`lib/features/vault_stats/presentation/vault_stats_screen.dart`**
    - افزودن `TextDirection.ltr` برای پسوند فایل `.JSON` در بخش پشتیبان‌گیری محلی.

13. **تست‌های به‌روزرسانی‌شده و جدید (`test/`)**
    - به‌روزرسانی تطابق رشته‌ها در `test/onboarding_screen_test.dart`، `test/stats_analytics_test.dart` و `test/task_detail_popup_test.dart`.
    - افزودن تست یکپارچگی داده دمو و تولید PDF: `test/demo_seed_and_pdf_test.dart`.

---

## ۲. سیستم ایزوله داده‌های نمایشی (Demo Data)

- **`lib/core/demo/damchin_demo_seed.dart`** و **`lib/main_demo.dart`** ایجاد شدند تا هنگام اجرای محیط نمایشی، پایگاه داده جداگانه (`damchin_demo_showcase.sqlite`)، تنظیمات ۱۴ روزه و `DemoFocusController` (تایمر در حال اجرا روی `۱۷:۴۱` همراه موسیقی آرامش‌بخش فعال و اتصال به کار «طراحی رابط کاربری») با داده واقعی ساخته شوند.
- این دو فایل **هیچ‌گونه import یا ارجاعی در `lib/main.dart` یا کد تولیدی نسخه Release ندارند** و نسخه نهایی فروشگاه کاملاً از داده دمو پاک است.
