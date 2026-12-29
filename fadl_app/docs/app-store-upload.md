# رفع «فضل» على App Store — خطوة بخطوة

دليل لأول رفع على حساب Apple Developer جديد. النصوص الجاهزة للنسخ في
[`store-listing.md`](store-listing.md)، والصور في [`store-assets/`](store-assets/).
البناء والتوقيع والرفع تتم على GitHub (جهاز Mac سحابي)، فلا تحتاج Mac ولا Xcode.

## ٠. قبل أي شيء

- عضوية Apple Developer لازم تكون **Active**. بعد الدفع تُعالَج خلال يومين عمل،
  وتصل رسالة تأكيد. قبلها يرفض App Store Connect الدخول بعبارة
  «Your Apple Account isn't enabled for App Store Connect».
- تأكد أن الحساب المسجَّل دخوله في المتصفح هو نفسه حساب الطلب.
- Team ID: [developer.apple.com/account](https://developer.apple.com/account) ← Membership details.

## ١. تسجيل معرّف الحزمة وإنشاء التطبيق (مرة واحدة)

1. App Store Connect ← Apps ← **+** ← New App.
2. الحقول:

| الخانة | القيمة |
|---|---|
| Platforms | iOS |
| Name | `فضل - قرآن وأذان وأذكار` (≤30 حرفًا؛ لو كان محجوزًا جرّب النسخة الإنجليزية) |
| Primary Language | Arabic |
| Bundle ID | `com.fadl.fadl` (يظهر في القائمة بعد أول بناء موقَّع، أو سجّله من Certificates, Identifiers & Profiles ← Identifiers) |
| SKU | `fadl-ios` (أي نص فريد، لا يظهر للمستخدمين) |
| User Access | Full Access |

الاسم والمعرّف لا يمكن تغيير المعرّف بعد الرفع الأول. لو رفضت Apple `com.fadl.fadl`
لأنه مسجَّل لحساب آخر، غيّره في الكود قبل أي رفع (انظر ملاحظة `store-listing.md`).

## ٢. مفتاح API والأسرار الأربعة (أنت تفعلها بنفسك)

1. App Store Connect ← Users and Access ← Integrations ← **App Store Connect API**
   ← Team Keys ← **+**. الاسم `fadl-ci`، الصلاحية **Admin** (يلزم ليُنشئ Xcode
   الشهادات والملفات التعريفية).
2. نزّل ملف `AuthKey_XXXX.p8` فورًا، فهو يُنزَّل **مرة واحدة فقط**.
3. في GitHub: Settings ← Secrets and variables ← Actions ← New repository secret:

| السر | المصدر |
|---|---|
| `APPLE_TEAM_ID` | Membership details |
| `APP_STORE_CONNECT_ISSUER_ID` | أعلى صفحة Keys (Issuer ID) |
| `APP_STORE_CONNECT_KEY_ID` | عمود Key ID للمفتاح |
| `APP_STORE_CONNECT_KEY_P8` | محتوى ملف `.p8` كاملًا بما فيه سطرا BEGIN/END |

لا ترسل أي منها في الشات ولا تضعها في الكود. وإن سرّبت المفتاح، ألغِه (Revoke) فورًا.

## ٣. البناء والرفع

1. تأكد أن `fadl_app/pubspec.yaml` على الإصدار المطلوب (حاليًا `1.0.8+9`).
   رقم البناء يأخذه الـ workflow تلقائيًا من `github.run_number`، فلا تعدّله يدويًا.
2. GitHub ← Actions ← **iOS TestFlight** ← Run workflow ← فرع `main`.
3. الخطوات: التحقق من الأسرار ← `flutter build ios --config-only` ← Archive ←
   Export والرفع. المدة 15–30 دقيقة، ثم 10–30 دقيقة معالجة عند Apple.
4. يظهر البناء في App Store Connect ← TestFlight. رسالة الفشل الأشهر:
   `Secret for ... is not set` (سر ناقص) أو خطأ توقيع (تأكد أن المفتاح Admin).

## ٤. التجربة على آيفون (TestFlight)

1. TestFlight ← Internal Testing ← أنشئ مجموعة وأضف نفسك (حساب Apple نفسه).
2. ثبّت تطبيق TestFlight على الآيفون وافتح الدعوة.
3. اختبر: الموقع والمواقيت والقبلة، المصحف، التلاوة بالخلفية وقفل الشاشة،
   إشعارات الأذان، الودجت، الوضع الليلي.

> **قيد iOS المعروف:** صوت إشعار الأذان على iOS لا يتعدى **30 ثانية** (حد Apple
> لأصوات الإشعارات). الأذان الكامل يعمل فقط والتطبيق مفتوح أو يشغّل صوتًا بالخلفية.
> اذكر ذلك في ملاحظات المراجعة ولا تَعِد بأذان كامل عند القفل.

## ٥. صفحة المتجر

كل النصوص جاهزة في [`store-listing.md`](store-listing.md). هنا مصدر كل خانة:

| الخانة في App Store Connect | القيمة / المصدر |
|---|---|
| Name | `فضل - قرآن وأذان وأذكار` / EN: `Fadl - Quran, Adhan & Adhkar` |
| Subtitle (≤30) | `مصحف ومواقيت وأذكار بلا إعلانات` / `Quran, prayer times, no ads` |
| Promotional Text (≤170) | `تطبيق إسلامي مجاني بلا إعلانات ولا حسابات، صدقة جارية على روح فضل سليم محمد صالح، رحمه الله.` |
| Description | `store-listing.md` ← الوصف الكامل (عربي، وإنجليزي كترجمة) |
| Keywords (≤100) | `store-listing.md` ← الكلمات المفتاحية |
| What's New | `store-listing.md` ← نص «ما الجديد» |
| Support URL | `https://ahmedelazaizi.github.io/Fadl-Quran/` |
| Privacy Policy URL | `https://ahmedelazaizi.github.io/Fadl-Quran/` |
| Category | Primary: Reference، Secondary: Lifestyle |
| Price | Free (Tier 0) |
| Age Rating | 4+ (كل أسئلة الاستبيان = None/No) |
| Copyright | `2026 <اسم المالك>` |

### الصور

- **الأيقونة 1024×1024** بلا شفافية ولا زوايا مدورة (Apple تدوّرها).
  الموجود `store-assets/icon-512.png` بحجم 512 فقط، فصدّر نسخة 1024 من المصدر
  (`tool/store/make_store_assets.py`).
- **لقطات الشاشة:** Apple تشترط مقاس iPhone **6.9" (1320×2868)** أو
  **6.7" (1290×2796)**، من 3 إلى 10 صور. لقطات أندرويد في `screenshots/` **لا تصلح**
  بمقاسها، فلا ترفعها. التقط لقطات حقيقية من iPhone/TestFlight أو أنتجها
  بمحاكي iOS، وتجنّب إطارات الأجهزة المزيّفة.
- الآيباد: التطبيق يعمل على iPad أيضًا، فيطلب 13" (2064×2752). لو أردت iPhone
  فقط فعطّل دعم iPad في Xcode قبل البناء.

## ٦. خصوصية التطبيق وملاحظات المراجعة

- **App Privacy** ← Data Collection ← **«No, we do not collect data from this app»**
  (تظهر: Data Not Collected).
- **Export compliance:** مضبوط مسبقًا `ITSAppUsesNonExemptEncryption = NO` في
  `Info.plist`، فلن يظهر السؤال.
- **Sign-in required:** No، فلا حساب تجريبي للمراجعين.
- **Content Rights:** نعم يملك الحقوق أو مرخَّص له. خط المصحف (`Al-Madinah` من
  DigitalKhatt) برخصة OFL، وخط الوضع الكبير من مجمع الملك فهد بإذنه (انظر
  [`kfgqpc-reply.md`](kfgqpc-reply.md)). تأكد من تراخيص التلاوات.
- **Notes for Review** (الصق):

```
Free charity app with no accounts, ads or in-app purchases.
Location is used on-device only to calculate prayer times and the qibla direction; the city can also be chosen manually. No data leaves the device.
Background audio is used only for Quran recitation and the adhan that the user starts or schedules.
Due to iOS limits, the adhan notification sound is up to 30 seconds.
```

- أذونات `Info.plist`: الموقع أثناء الاستخدام (`NSLocationWhenInUseUsageDescription`
  موجود بنص عربي واضح)، والصوت بالخلفية (`UIBackgroundModes = audio`).

## ٧. الإرسال للمراجعة

1. App Store Connect ← النسخة 1.0.8 ← Build ← اختر البناء المرفوع.
2. أكمل كل الحقول الحمراء (لقطات الشاشة، الخصوصية، التصنيف العمري).
3. **Add for Review** ← **Submit to App Review**. المراجعة غالبًا 24–48 ساعة.
4. الإصدار: Manual release أفضل في أول مرة لتراجع الصفحة بعد الموافقة.

## أسباب رفض متوقعة

| السبب | العلاج |
|---|---|
| 4.2 Minimum Functionality | التطبيق غني بالميزات، يكفي ذكرها في الملاحظات |
| 2.1 Information Needed (الصوت بالخلفية) | وضّح في الملاحظات أن الصوت تلاوة/أذان يبدؤه المستخدم |
| 5.1.1 Privacy (الموقع) | نص إذن الموقع واضح، وإمكانية اختيار المدينة يدويًا |
| 4.1 Copycat / الاسم | الاسم الكامل فيه وصف، فلا يتعارض مع تطبيق آخر |
| لقطات بمقاس خاطئ | استخدم مقاسات الفقرة ٥ |

## كل تحديث لاحق

1. ارفع الإصدار في `pubspec.yaml` (مثلًا `1.0.9+10`)، ثم ادمج في `main`.
2. شغّل **iOS TestFlight**، ثم اختر البناء الجديد في صفحة النسخة وأرسله للمراجعة.
