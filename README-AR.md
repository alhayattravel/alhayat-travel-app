# تطبيق ALHAYAT TRAVEL (الإصدار 2.0)

## خطوات التشغيل
1. ارفع `alhayat-travel-app.zip` إلى جذر المستودع (يفكّه unpack.yml).
2. حدّث `.github/workflows/build-app.yml` يدوياً بالكود الجديد.
3. أضف أسرار GitHub: `KEYSTORE_BASE64` و`KEYSTORE_PASSWORD` و`KEY_ALIAS` و`KEY_PASSWORD` و`GOOGLE_SERVICES_JSON_BASE64`.
4. أضف بصمة SHA-1 في Firebase (Project settings ← تطبيق Android `com.alhayattravels.app`)، ثم نزّل google-services.json من جديد وحدّث السر.

## البنية
- الواجهات أصلية (Flutter). محركات النتائج هي نفسها محركات الموقع داخل متصفح داخلي (`lib/screens/web_screen.dart`):
  الطيران عبر `results.html`، والفنادق Stay22، والسيارات GetRentacar وDiscoverCars.
- الأسعار في الرئيسية مخزنة من Cloudflare Worker (alhayat-api).
- `lib/site_data.dart` مولّد من بيانات index.html.

## الإشعارات
من Firebase Console ← Messaging. المواضيع: `all` و`lang_ar` و`lang_en` و`lang_tr`.
لفتح رابط عند الضغط أضف بيانات مخصصة: المفتاح `url` وقيمته رابط https.

## الإصدار 3.0 (أصلي 100%)
- نتائج الطيران بشاشات Flutter من `/flights` مع شريط "تعديل البحث" والفرز والتصفية؛ الحجز يفتح المزوّد عند زر "احجز الآن" فقط.
- الفنادق والسيارات: نموذج بحث موحد + شاشة نتائج أصلية. تظهر القوائم تلقائياً إذا أضاف الـ Worker المسارين `/hotels` و`/cars` (JSON: name, price, image, book...). قبل ذلك يظهر زر واحد يفتح المزوّد.
- جديد: مسارات شائعة، وجهات مميزة (مع التفاصيل)، خريطة الأسعار، عروض الأسبوع (كل العروض + المزيد)، العروض، المقالات، من نحن/الشروط/الخصوصية/تواصل/لماذا نحن.
- تمت إزالة WebView بالكامل. المحتوى في `assets/data/*.json` مولّد من الموقع.
