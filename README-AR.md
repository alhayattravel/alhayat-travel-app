# ALHAYAT TRAVEL — تطبيق Flutter أصلي

تطبيق أندرويد أصلي (ليس WebView) لموقع alhayattravels.com. يتصل بنفس Cloudflare Worker ونفس مشروع Firebase (`alhaya-travel`).
اسم الحزمة: `com.alhayattravels.app`

## هيكل المستودع
- `pubspec.yaml` — المكتبات
- `.github/workflows/build-app.yml` — يبني APK و AAB تلقائياً ويرفعهما كـ Artifacts
- `lib/main.dart` — البداية + الثيم الكحلي/الذهبي + اللغات الثلاث
- `lib/l10n/app_translations.dart` — الترجمات (عربي/إنجليزي/تركي)
- `lib/services/api_service.dart` — الاتصال بالـ Worker + روابط الحجز
- `lib/services/auth_service.dart` — Google Sign-In الأصلي + البريد + حذف الحساب
- `lib/state/app_state.dart` — اللغة، العملة، المفضلة، البحث الأخير (مزامنة Firestore)
- `lib/screens/` — الرئيسية، النتائج، رحلاتي، استكشف، حسابي
- `lib/widgets/common.dart` — مكونات مشتركة (اختيار المطار، التاريخ...)

## الخطوات المطلوبة منك (مرة واحدة)

### 1) Firebase (مشروع alhaya-travel)
1. Project settings ← Your apps ← **Add app ← Android**.
2. Package name: `com.alhayattravels.app` — اسم التطبيق: ALHAYAT TRAVEL.
3. أضف بصمة **SHA-1** (ضرورية لتسجيل جوجل الأصلي):
   - بصمة مفتاح الرفع (انظر الخطوة 3)، وبعد رفع التطبيق على Play أضف أيضاً بصمة **App signing key** من Play Console ← App integrity.
4. نزّل `google-services.json` **بعد** إضافة البصمات (حتى يحتوي على عميل OAuth للأندرويد).
5. حوّله إلى Base64 وضعه كـ Secret (الخطوة 2):
   - Linux/Mac: `base64 -w0 google-services.json`
   - Windows PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("google-services.json"))`
6. Authentication ← Sign-in method: تأكد أن **Google** و **Email/Password** مفعّلان (مفعّلان في الموقع).
7. قواعد Firestore الحالية تكفي: التطبيق يحفظ المفضلة داخل مستند المستخدم نفسه `users/{uid}` (الحقلان `app_favorites` و `app_recent`) وهو مسموح لصاحبه فقط.

### 2) GitHub (مستودع alhayat-travel-app) ← Settings ← Secrets and variables ← Actions
| Secret | القيمة |
|---|---|
| `GOOGLE_SERVICES_JSON_BASE64` | محتوى google-services.json بصيغة Base64 |
| `KEYSTORE_BASE64` | (لنشر Play) ملف المفتاح بصيغة Base64 |
| `KEYSTORE_PASSWORD` | كلمة مرور الـ keystore |
| `KEY_ALIAS` | اسم المفتاح (مثلاً upload) |
| `KEY_PASSWORD` | كلمة مرور المفتاح |

بدون الـ Secrets الأربعة الأخيرة يُبنى التطبيق بتوقيع تجريبي (يصلح للتجربة فقط، **لا يُقبل على Google Play**).

### 3) إنشاء مفتاح الرفع (مرة واحدة، على جهازك)
```
keytool -genkey -v -keystore upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
keytool -list -v -keystore upload.jks -alias upload      # لقراءة SHA-1 وإضافته في Firebase
base64 -w0 upload.jks                                      # قيمة KEYSTORE_BASE64
```
احتفظ بنسخة آمنة من `upload.jks` وكلمات المرور (ضياعها يصعّب تحديث التطبيق).

### 4) البناء
ادفع الملفات إلى فرع `main` (أو Actions ← Build ← Run workflow). بعد 10–15 دقيقة تجد في صفحة التشغيل الـ Artifact `alhayat-app-release` وفيه `app-release.apk` و `app-release.aab`.

### 5) Cloudflare Worker
- **لا تحتاج تعديل `ALLOWED_ORIGINS`**: التطبيق يرسل الترويسة `Origin: https://alhayattravels.com` تماماً كالموقع، فيقبله الـ Worker كما هو. (تطبيقات الموبايل لا ترسل Origin تلقائياً، لذلك أضفناها يدوياً.)
- السيارات: التطبيق يطلب `GET /cars` من الـ Worker. هذا المسار **غير موجود بعد**؛ لذلك تعرض شاشة السيارات حالياً رسالة "قريباً" مع زر واتساب ولا تعرض أي أسعار وهمية. عند توفر بيانات DiscoverCars API يُضاف المسار في الـ Worker (أرسل لي ملف الـ Worker الحالي) وتظهر البطاقات تلقائياً بدون تحديث التطبيق، إن التزم الرد بهذا الشكل:
  `[{"name","category","supplier","image","url","price","currency"}]`.

### 6) Google Play
سياسة الخصوصية: `https://alhayattravels.com/ar/privacy/` — رابط حذف الحساب: `https://alhayattravels.com/delete-account.html` — والحذف متاح أيضاً داخل التطبيق (حسابي ← حذف حسابي).
حساب المطوّر الشخصي الجديد يحتاج اختباراً مغلقاً بـ 12 مختبِراً لمدة 14 يوماً قبل الإنتاج.

## ملاحظات
- لا توجد أسعار ثابتة: كل الأسعار حيّة من الـ Worker، والعروض/الوجهات بلا سعر لا تُعرض.
- الحجز يفتح روابط الشركاء (Custom Tabs) بمعرفات `shmarker=758619` و `trs=564484` والفنادق `aid=alhayattravel`.
- مجموعات Firestore الأخرى (newsletter / alh_real_offers) لا يستخدمها التطبيق.
