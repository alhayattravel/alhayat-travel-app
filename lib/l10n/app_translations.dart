/// ترجمات التطبيق: العربية (ar) والإنجليزية (en) والتركية (tr).
class Tr {
  static const supported = ['ar', 'en', 'tr'];

  static String get(String lang, String key) {
    final m = _d[key];
    if (m == null) return key;
    return m[lang] ?? m['en'] ?? key;
  }

  static const Map<String, Map<String, String>> _d = {
    'app_name': {'ar': 'ALHAYAT TRAVEL', 'en': 'ALHAYAT TRAVEL', 'tr': 'ALHAYAT TRAVEL'},
    'tagline': {
      'ar': 'قارن أسعار السفر واحجز بأفضل سعر',
      'en': 'Compare travel prices and book at the best rate',
      'tr': 'Seyahat fiyatlarını karşılaştırın, en iyi fiyatla rezervasyon yapın'
    },
    // التنقل
    'nav_home': {'ar': 'الرئيسية', 'en': 'Home', 'tr': 'Ana sayfa'},
    'nav_saved': {'ar': 'رحلاتي', 'en': 'Saved', 'tr': 'Kaydedilenler'},
    'nav_explore': {'ar': 'استكشف', 'en': 'Explore', 'tr': 'Keşfet'},
    'nav_profile': {'ar': 'حسابي', 'en': 'Profile', 'tr': 'Hesabım'},
    // التبويبات
    'tab_flights': {'ar': 'الطيران', 'en': 'Flights', 'tr': 'Uçuşlar'},
    'tab_hotels': {'ar': 'الفنادق', 'en': 'Hotels', 'tr': 'Oteller'},
    'tab_cars': {'ar': 'السيارات', 'en': 'Cars', 'tr': 'Araçlar'},
    // الطيران
    'oneway': {'ar': 'ذهاب فقط', 'en': 'One way', 'tr': 'Tek yön'},
    'roundtrip': {'ar': 'ذهاب وعودة', 'en': 'Round trip', 'tr': 'Gidiş-dönüş'},
    'multicity': {'ar': 'وجهات متعددة', 'en': 'Multi-city', 'tr': 'Çoklu şehir'},
    'from': {'ar': 'من', 'en': 'From', 'tr': 'Nereden'},
    'to': {'ar': 'إلى', 'en': 'To', 'tr': 'Nereye'},
    'select_airport': {'ar': 'اختر المطار أو المدينة', 'en': 'Choose airport or city', 'tr': 'Havalimanı veya şehir seçin'},
    'search_airport_hint': {'ar': 'اكتب اسم المدينة أو المطار', 'en': 'Type a city or airport', 'tr': 'Şehir veya havalimanı yazın'},
    'depart': {'ar': 'تاريخ الذهاب', 'en': 'Departure', 'tr': 'Gidiş'},
    'return': {'ar': 'تاريخ العودة', 'en': 'Return', 'tr': 'Dönüş'},
    'select_date': {'ar': 'اختر التاريخ', 'en': 'Select date', 'tr': 'Tarih seçin'},
    'passengers': {'ar': 'المسافرون والدرجة', 'en': 'Passengers & class', 'tr': 'Yolcular ve sınıf'},
    'pax_unit': {'ar': 'مسافر', 'en': 'passenger(s)', 'tr': 'yolcu'},
    'adults': {'ar': 'بالغون', 'en': 'Adults', 'tr': 'Yetişkin'},
    'children': {'ar': 'أطفال', 'en': 'Children', 'tr': 'Çocuk'},
    'infants': {'ar': 'رضّع', 'en': 'Infants', 'tr': 'Bebek'},
    'class_economy': {'ar': 'سياحية', 'en': 'Economy', 'tr': 'Ekonomi'},
    'class_premium': {'ar': 'سياحية مميزة', 'en': 'Premium economy', 'tr': 'Premium ekonomi'},
    'class_business': {'ar': 'رجال الأعمال', 'en': 'Business', 'tr': 'Business'},
    'class_first': {'ar': 'الأولى', 'en': 'First', 'tr': 'First'},
    'add_leg': {'ar': 'إضافة رحلة', 'en': 'Add flight', 'tr': 'Uçuş ekle'},
    'remove': {'ar': 'حذف', 'en': 'Remove', 'tr': 'Kaldır'},
    'flight_n': {'ar': 'الرحلة', 'en': 'Flight', 'tr': 'Uçuş'},
    'search_flights': {'ar': 'ابحث عن رحلات', 'en': 'Search flights', 'tr': 'Uçuş ara'},
    'done': {'ar': 'تم', 'en': 'Done', 'tr': 'Tamam'},
    'cancel': {'ar': 'إلغاء', 'en': 'Cancel', 'tr': 'İptal'},
    'fill_all': {'ar': 'من فضلك أكمل بيانات البحث', 'en': 'Please complete the search details', 'tr': 'Lütfen arama bilgilerini tamamlayın'},
    'same_airport': {'ar': 'مدينتا المغادرة والوصول متطابقتان', 'en': 'Origin and destination are the same', 'tr': 'Kalkış ve varış aynı'},
    // الفنادق
    'city': {'ar': 'المدينة', 'en': 'City', 'tr': 'Şehir'},
    'checkin': {'ar': 'الدخول', 'en': 'Check-in', 'tr': 'Giriş'},
    'checkout': {'ar': 'الخروج', 'en': 'Check-out', 'tr': 'Çıkış'},
    'rooms': {'ar': 'الغرف', 'en': 'Rooms', 'tr': 'Oda'},
    'guests': {'ar': 'النزلاء', 'en': 'Guests', 'tr': 'Misafir'},
    'search_hotels': {'ar': 'قارن أسعار الفنادق', 'en': 'Compare hotel prices', 'tr': 'Otel fiyatlarını karşılaştır'},
    // السيارات
    'pickup': {'ar': 'موقع الاستلام', 'en': 'Pick-up location', 'tr': 'Alış yeri'},
    'dropoff': {'ar': 'موقع التسليم', 'en': 'Drop-off location', 'tr': 'Teslim yeri'},
    'same_dropoff': {'ar': 'التسليم في نفس الموقع', 'en': 'Return to same location', 'tr': 'Aynı yerde teslim'},
    'pickup_date': {'ar': 'تاريخ الاستلام', 'en': 'Pick-up date', 'tr': 'Alış tarihi'},
    'dropoff_date': {'ar': 'تاريخ التسليم', 'en': 'Drop-off date', 'tr': 'Teslim tarihi'},
    'driver_age': {'ar': 'عمر السائق', 'en': 'Driver age', 'tr': 'Sürücü yaşı'},
    'search_cars': {'ar': 'ابحث عن سيارات', 'en': 'Search cars', 'tr': 'Araç ara'},
    'cars_soon_title': {'ar': 'مقارنة أسعار السيارات قريباً', 'en': 'Car price comparison is coming soon', 'tr': 'Araç fiyat karşılaştırması yakında'},
    'cars_soon_body': {
      'ar': 'نجهّز لك بحث السيارات بأسعار حيّة في وجهتك. يمكنك الآن طلب سيارتك عبر واتساب.',
      'en': 'We are preparing live car prices for your destination. You can request a car on WhatsApp now.',
      'tr': 'Varış noktanız için canlı araç fiyatlarını hazırlıyoruz. Şimdi WhatsApp\'tan araç talep edebilirsiniz.'
    },
    'cars_whatsapp': {'ar': 'اطلب سيارتك عبر واتساب', 'en': 'Request a car on WhatsApp', 'tr': 'WhatsApp\'tan araç talep et'},
    'book_car': {'ar': 'احجز السيارة', 'en': 'Book car', 'tr': 'Aracı rezerve et'},
    'per_day': {'ar': 'لليوم', 'en': 'per day', 'tr': 'günlük'},
    // الرئيسية
    'featured_deals': {'ar': 'عروض مميزة', 'en': 'Featured deals', 'tr': 'Öne çıkan fırsatlar'},
    'from_price': {'ar': 'ابتداءً من', 'en': 'from', 'tr': 'başlayan'},
    'deals_from': {'ar': 'أرخص الأسعار من', 'en': 'Cheapest prices from', 'tr': 'En ucuz fiyatlar:'},
    // النتائج
    'results': {'ar': 'نتائج البحث', 'en': 'Search results', 'tr': 'Arama sonuçları'},
    'sort_cheapest': {'ar': 'الأرخص', 'en': 'Cheapest', 'tr': 'En ucuz'},
    'sort_fastest': {'ar': 'الأسرع', 'en': 'Fastest', 'tr': 'En hızlı'},
    'direct_only': {'ar': 'مباشرة فقط', 'en': 'Direct only', 'tr': 'Sadece direkt'},
    'direct': {'ar': 'مباشرة', 'en': 'Direct', 'tr': 'Direkt'},
    'stop': {'ar': 'توقف', 'en': 'stop', 'tr': 'aktarma'},
    'stops': {'ar': 'توقفات', 'en': 'stops', 'tr': 'aktarma'},
    'book_now': {'ar': 'احجز الآن', 'en': 'Book now', 'tr': 'Şimdi rezerve et'},
    'no_results': {
      'ar': 'لا توجد نتائج لهذه التواريخ. جرّب تواريخ أخرى.',
      'en': 'No results for these dates. Try other dates.',
      'tr': 'Bu tarihler için sonuç yok. Başka tarihler deneyin.'
    },
    'load_error': {'ar': 'تعذّر تحميل النتائج. تحقق من الاتصال وحاول مجدداً.', 'en': 'Could not load results. Check your connection and try again.', 'tr': 'Sonuçlar yüklenemedi. Bağlantınızı kontrol edip tekrar deneyin.'},
    'retry': {'ar': 'إعادة المحاولة', 'en': 'Retry', 'tr': 'Tekrar dene'},
    'saved': {'ar': 'تم الحفظ', 'en': 'Saved', 'tr': 'Kaydedildi'},
    'removed': {'ar': 'تمت الإزالة', 'en': 'Removed', 'tr': 'Kaldırıldı'},
    'per_person_note': {'ar': 'الأسعار إرشادية وتتحدّث عند الحجز', 'en': 'Prices are indicative and update at booking', 'tr': 'Fiyatlar tahminidir, rezervasyonda güncellenir'},
    // المحفوظات
    'saved_empty': {'ar': 'لا توجد عناصر محفوظة بعد. اضغط على النجمة في نتائج البحث لحفظ رحلة.', 'en': 'Nothing saved yet. Tap the star in search results to save a flight.', 'tr': 'Henüz kayıt yok. Bir uçuşu kaydetmek için sonuçlarda yıldıza dokunun.'},
    'recent_searches': {'ar': 'عمليات البحث الأخيرة', 'en': 'Recent searches', 'tr': 'Son aramalar'},
    'saved_flights': {'ar': 'الرحلات المحفوظة', 'en': 'Saved flights', 'tr': 'Kayıtlı uçuşlar'},
    // استكشف
    'explore_title': {'ar': 'استكشف وجهات مقترحة', 'en': 'Explore suggested destinations', 'tr': 'Önerilen destinasyonları keşfedin'},
    'explore_from': {'ar': 'الأسعار من', 'en': 'Prices from', 'tr': 'Fiyatlar'},
    'tap_to_search': {'ar': 'اضغط للبحث', 'en': 'Tap to search', 'tr': 'Aramak için dokunun'},
    // الحساب
    'login': {'ar': 'تسجيل الدخول', 'en': 'Sign in', 'tr': 'Giriş yap'},
    'register': {'ar': 'إنشاء حساب', 'en': 'Create account', 'tr': 'Hesap oluştur'},
    'email': {'ar': 'البريد الإلكتروني', 'en': 'Email', 'tr': 'E-posta'},
    'password': {'ar': 'كلمة المرور', 'en': 'Password', 'tr': 'Şifre'},
    'full_name': {'ar': 'الاسم الكامل', 'en': 'Full name', 'tr': 'Ad soyad'},
    'google_continue': {'ar': 'المتابعة باستخدام Google', 'en': 'Continue with Google', 'tr': 'Google ile devam et'},
    'or': {'ar': 'أو', 'en': 'or', 'tr': 'veya'},
    'logout': {'ar': 'تسجيل الخروج', 'en': 'Sign out', 'tr': 'Çıkış yap'},
    'welcome': {'ar': 'أهلاً بك', 'en': 'Welcome', 'tr': 'Hoş geldiniz'},
    'have_account': {'ar': 'لديك حساب؟ سجّل الدخول', 'en': 'Have an account? Sign in', 'tr': 'Hesabınız var mı? Giriş yapın'},
    'no_account': {'ar': 'ليس لديك حساب؟ أنشئ حساباً', 'en': 'No account? Create one', 'tr': 'Hesabınız yok mu? Oluşturun'},
    'login_to_sync': {'ar': 'سجّل الدخول لمزامنة مفضلتك وعمليات بحثك بين أجهزتك.', 'en': 'Sign in to sync your favourites and searches across devices.', 'tr': 'Favorilerinizi ve aramalarınızı cihazlar arasında eşitlemek için giriş yapın.'},
    'language': {'ar': 'اللغة', 'en': 'Language', 'tr': 'Dil'},
    'currency': {'ar': 'العملة', 'en': 'Currency', 'tr': 'Para birimi'},
    'privacy': {'ar': 'سياسة الخصوصية', 'en': 'Privacy policy', 'tr': 'Gizlilik politikası'},
    'terms': {'ar': 'الشروط والأحكام', 'en': 'Terms & conditions', 'tr': 'Şartlar ve koşullar'},
    'website': {'ar': 'موقعنا alhayattravels.com', 'en': 'Our website alhayattravels.com', 'tr': 'Web sitemiz alhayattravels.com'},
    'contact_whatsapp': {'ar': 'تواصل معنا عبر واتساب', 'en': 'Contact us on WhatsApp', 'tr': 'WhatsApp ile iletişim'},
    'delete_account': {'ar': 'حذف حسابي', 'en': 'Delete my account', 'tr': 'Hesabımı sil'},
    'delete_warn': {
      'ar': 'سيتم حذف حسابك وبياناتك نهائياً ولا يمكن التراجع عن ذلك.',
      'en': 'Your account and data will be permanently deleted. This cannot be undone.',
      'tr': 'Hesabınız ve verileriniz kalıcı olarak silinecek. Bu işlem geri alınamaz.'
    },
    'delete_confirm': {'ar': 'نعم، احذف حسابي نهائياً', 'en': 'Yes, permanently delete my account', 'tr': 'Evet, hesabımı kalıcı olarak sil'},
    'deleted_ok': {'ar': 'تم حذف حسابك وبياناتك.', 'en': 'Your account and data were deleted.', 'tr': 'Hesabınız ve verileriniz silindi.'},
    'auth_unavailable': {'ar': 'خدمة الحساب غير متاحة حالياً.', 'en': 'Account service is currently unavailable.', 'tr': 'Hesap hizmeti şu anda kullanılamıyor.'},
    'err_wrong_password': {'ar': 'البريد أو كلمة المرور غير صحيحة.', 'en': 'Wrong email or password.', 'tr': 'E-posta veya şifre hatalı.'},
    'err_email_in_use': {'ar': 'هذا البريد مسجّل بالفعل.', 'en': 'This email is already registered.', 'tr': 'Bu e-posta zaten kayıtlı.'},
    'err_weak_password': {'ar': 'كلمة المرور ضعيفة (6 أحرف على الأقل).', 'en': 'Password too weak (min 6 characters).', 'tr': 'Şifre çok zayıf (en az 6 karakter).'},
    'err_invalid_email': {'ar': 'البريد الإلكتروني غير صالح.', 'en': 'Invalid email address.', 'tr': 'Geçersiz e-posta adresi.'},
    'err_recent_login': {'ar': 'لأسباب أمنية أعد تسجيل الدخول ثم حاول مجدداً.', 'en': 'For security, sign in again and retry.', 'tr': 'Güvenlik için tekrar giriş yapıp yeniden deneyin.'},
    'err_generic': {'ar': 'حدث خطأ، حاول مرة أخرى.', 'en': 'Something went wrong, please try again.', 'tr': 'Bir hata oluştu, tekrar deneyin.'},
  };
}
