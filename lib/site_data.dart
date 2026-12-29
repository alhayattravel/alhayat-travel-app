// مولّد آلياً من index.html (نفس بيانات الموقع).

class City {
  final String code, wiki, ar, en, tr;
  const City(this.code, this.wiki, this.ar, this.en, this.tr);
  String name(String l) => l == 'ar' ? ar : (l == 'tr' ? tr : en);
}

class Country {
  final String iso, flag, ar, en, tr;
  final List<City> cities;
  const Country(this.iso, this.flag, this.ar, this.en, this.tr, this.cities);
  String name(String l) => l == 'ar' ? ar : (l == 'tr' ? tr : en);
}

const List<Country> kCountries = [
  Country('TR', '🇹🇷', 'تركيا', 'Türkiye', 'Türkiye', [
    City('IST', 'Istanbul', 'إسطنبول', 'Istanbul', 'İstanbul'),
    City('AYT', 'Antalya', 'أنطاليا', 'Antalya', 'Antalya'),
    City('ESB', 'Ankara', 'أنقرة', 'Ankara', 'Ankara'),
    City('ADB', 'İzmir', 'إزمير', 'Izmir', 'İzmir'),
    City('TZX', 'Trabzon', 'طرابزون', 'Trabzon', 'Trabzon'),
  ]),
  Country('EG', '🇪🇬', 'مصر', 'Egypt', 'Mısır', [
    City('CAI', 'Cairo', 'القاهرة', 'Cairo', 'Kahire'),
    City('SSH', 'Sharm_El_Sheikh', 'شرم الشيخ', 'Sharm El Sheikh', 'Şarm El-Şeyh'),
    City('HRG', 'Hurghada', 'الغردقة', 'Hurghada', 'Hurgada'),
    City('ALY', 'Alexandria', 'الإسكندرية', 'Alexandria', 'İskenderiye'),
    City('LXR', 'Luxor', 'الأقصر', 'Luxor', 'Luksor'),
  ]),
  Country('TH', '🇹🇭', 'تايلاند', 'Thailand', 'Tayland', [
    City('BKK', 'Bangkok', 'بانكوك', 'Bangkok', 'Bangkok'),
    City('HKT', 'Phuket_City', 'بوكيت', 'Phuket', 'Phuket'),
    City('CNX', 'Chiang_Mai', 'شيانغ ماي', 'Chiang Mai', 'Chiang Mai'),
    City('USM', 'Ko_Samui', 'كو ساموي', 'Koh Samui', 'Koh Samui'),
  ]),
  Country('ES', '🇪🇸', 'إسبانيا', 'Spain', 'İspanya', [
    City('MAD', 'Madrid', 'مدريد', 'Madrid', 'Madrid'),
    City('BCN', 'Barcelona', 'برشلونة', 'Barcelona', 'Barselona'),
    City('AGP', 'Málaga', 'مالقة', 'Malaga', 'Malaga'),
    City('VLC', 'Valencia', 'فالنسيا', 'Valencia', 'Valensiya'),
  ]),
  Country('GE', '🇬🇪', 'جورجيا', 'Georgia', 'Gürcistan', [
    City('TBS', 'Tbilisi', 'تبليسي', 'Tbilisi', 'Tiflis'),
    City('BUS', 'Batumi', 'باتومي', 'Batumi', 'Batum'),
  ]),
  Country('AZ', '🇦🇿', 'أذربيجان', 'Azerbaijan', 'Azerbaycan', [
    City('BAK', 'Baku', 'باكو', 'Baku', 'Bakü'),
    City('GNJ', 'Ganja,_Azerbaijan', 'غنجة', 'Ganja', 'Gence'),
  ]),
  Country('GB', '🇬🇧', 'بريطانيا', 'United Kingdom', 'Birleşik Krallık', [
    City('LON', 'London', 'لندن', 'London', 'Londra'),
    City('MAN', 'Manchester', 'مانشستر', 'Manchester', 'Manchester'),
    City('EDI', 'Edinburgh', 'إدنبرة', 'Edinburgh', 'Edinburgh'),
    City('BHX', 'Birmingham', 'برمنغهام', 'Birmingham', 'Birmingham'),
  ]),
  Country('DE', '🇩🇪', 'ألمانيا', 'Germany', 'Almanya', [
    City('BER', 'Berlin', 'برلين', 'Berlin', 'Berlin'),
    City('MUC', 'Munich', 'ميونخ', 'Munich', 'Münih'),
    City('FRA', 'Frankfurt', 'فرانكفورت', 'Frankfurt', 'Frankfurt'),
    City('HAM', 'Hamburg', 'هامبورغ', 'Hamburg', 'Hamburg'),
  ]),
  Country('IT', '🇮🇹', 'إيطاليا', 'Italy', 'İtalya', [
    City('ROM', 'Rome', 'روما', 'Rome', 'Roma'),
    City('MIL', 'Milan', 'ميلانو', 'Milan', 'Milano'),
    City('VCE', 'Venice', 'البندقية', 'Venice', 'Venedik'),
    City('NAP', 'Naples', 'نابولي', 'Naples', 'Napoli'),
  ]),
  Country('FR', '🇫🇷', 'فرنسا', 'France', 'Fransa', [
    City('PAR', 'Paris', 'باريس', 'Paris', 'Paris'),
    City('NCE', 'Nice', 'نيس', 'Nice', 'Nice'),
    City('LYS', 'Lyon', 'ليون', 'Lyon', 'Lyon'),
  ]),
  Country('MY', '🇲🇾', 'ماليزيا', 'Malaysia', 'Malezya', [
    City('KUL', 'Kuala_Lumpur', 'كوالالمبور', 'Kuala Lumpur', 'Kuala Lumpur'),
    City('PEN', 'George_Town,_Penang', 'بينانغ', 'Penang', 'Penang'),
    City('LGK', 'Langkawi', 'لنكاوي', 'Langkawi', 'Langkawi'),
  ]),
  Country('IN', '🇮🇳', 'الهند', 'India', 'Hindistan', [
    City('DEL', 'Delhi', 'دلهي', 'Delhi', 'Delhi'),
    City('BOM', 'Mumbai', 'مومباي', 'Mumbai', 'Mumbai'),
    City('BLR', 'Bangalore', 'بنغالور', 'Bengaluru', 'Bengaluru'),
    City('COK', 'Kochi', 'كوتشي', 'Kochi', 'Kochi'),
  ]),
  Country('SA', '🇸🇦', 'السعودية', 'Saudi Arabia', 'Suudi Arabistan', [
    City('JED', 'Jeddah', 'جدة', 'Jeddah', 'Cidde'),
    City('RUH', 'Riyadh', 'الرياض', 'Riyadh', 'Riyad'),
    City('MED', 'Medina', 'المدينة المنورة', 'Medina', 'Medine'),
    City('DMM', 'Dammam', 'الدمام', 'Dammam', 'Dammam'),
  ]),
  Country('OM', '🇴🇲', 'عُمان', 'Oman', 'Umman', [
    City('MCT', 'Muscat,_Oman', 'مسقط', 'Muscat', 'Maskat'),
    City('SLL', 'Salalah', 'صلالة', 'Salalah', 'Salalah'),
  ]),
  Country('MA', '🇲🇦', 'المغرب', 'Morocco', 'Fas', [
    City('CMN', 'Casablanca', 'الدار البيضاء', 'Casablanca', 'Kazablanka'),
    City('RAK', 'Marrakesh', 'مراكش', 'Marrakech', 'Marakeş'),
    City('TNG', 'Tangier', 'طنجة', 'Tangier', 'Tanca'),
  ]),
  Country('JO', '🇯🇴', 'الأردن', 'Jordan', 'Ürdün', [
    City('AMM', 'Amman', 'عمّان', 'Amman', 'Amman'),
    City('AQJ', 'Aqaba', 'العقبة', 'Aqaba', 'Akabe'),
  ]),
  Country('BA', '🇧🇦', 'البوسنة', 'Bosnia', 'Bosna Hersek', [
    City('SJJ', 'Sarajevo', 'سراييفو', 'Sarajevo', 'Saraybosna'),
  ]),
  Country('GR', '🇬🇷', 'اليونان', 'Greece', 'Yunanistan', [
    City('ATH', 'Athens', 'أثينا', 'Athens', 'Atina'),
    City('JTR', 'Santorini', 'سانتوريني', 'Santorini', 'Santorini'),
    City('HER', 'Heraklion', 'هيراكليون', 'Heraklion', 'Heraklion'),
  ]),
  Country('MV', '🇲🇻', 'المالديف', 'Maldives', 'Maldivler', [
    City('MLE', 'Malé', 'ماليه', 'Malé', 'Malé'),
  ]),
  Country('UZ', '🇺🇿', 'أوزبكستان', 'Uzbekistan', 'Özbekistan', [
    City('TAS', 'Tashkent', 'طشقند', 'Tashkent', 'Taşkent'),
    City('SKD', 'Samarkand', 'سمرقند', 'Samarkand', 'Semerkant'),
  ]),
  Country('LB', '🇱🇧', 'لبنان', 'Lebanon', 'Lübnan', [
    City('BEY', 'Beirut', 'بيروت', 'Beirut', 'Beyrut'),
  ]),
  Country('AE', '🇦🇪', 'الإمارات', 'UAE', 'BAE', [
    City('DXB', 'Dubai', 'دبي', 'Dubai', 'Dubai'),
    City('AUH', 'Abu_Dhabi', 'أبوظبي', 'Abu Dhabi', 'Abu Dabi'),
    City('SHJ', 'Sharjah', 'الشارقة', 'Sharjah', 'Şarika'),
  ]),
  Country('QA', '🇶🇦', 'قطر', 'Qatar', 'Katar', [
    City('DOH', 'Doha', 'الدوحة', 'Doha', 'Doha'),
  ]),
  Country('KW', '🇰🇼', 'الكويت', 'Kuwait', 'Kuveyt', [
    City('KWI', 'Kuwait_City', 'الكويت', 'Kuwait City', 'Kuveyt'),
  ]),
  Country('BH', '🇧🇭', 'البحرين', 'Bahrain', 'Bahreyn', [
    City('BAH', 'Manama', 'المنامة', 'Manama', 'Manama'),
  ]),
];

const Map<String, String> kTzAirport = {
  'Asia/Dubai': 'DXB',
  'Asia/Riyadh': 'RUH',
  'Africa/Cairo': 'CAI',
  'Europe/Istanbul': 'IST',
  'Asia/Kuwait': 'KWI',
  'Asia/Qatar': 'DOH',
  'Asia/Muscat': 'MCT',
  'Asia/Bahrain': 'BAH',
  'Asia/Amman': 'AMM',
  'Europe/London': 'LON',
  'Asia/Baghdad': 'BGW',
  'Asia/Beirut': 'BEY',
  'Africa/Casablanca': 'CMN',
  'Asia/Kolkata': 'DEL',
  'Asia/Calcutta': 'DEL',
  'Europe/Paris': 'PAR',
  'Europe/Berlin': 'BER',
  'Asia/Karachi': 'KHI',
  'Asia/Tashkent': 'TAS',
  'Asia/Baku': 'BAK',
  'Asia/Tbilisi': 'TBS',
  'Europe/Madrid': 'MAD',
  'Europe/Rome': 'ROM',
  'Asia/Bangkok': 'BKK',
  'Asia/Kuala_Lumpur': 'KUL',
  'Africa/Tunis': 'TUN',
  'Africa/Algiers': 'ALG',
};

const List<String> kWeekendPool = ['AYT', 'TBS', 'BAK', 'IST', 'CAI', 'SSH', 'AMM', 'MCT', 'TAS', 'JED', 'BAH', 'DOH', 'SJJ'];

const List<String> kCurrencies = [
 'USD', 'EUR', 'GBP', 'AED', 'SAR', 'EGP', 'KWD', 'QAR', 'BHD', 'OMR', 'JOD', 'IQD', 'LBP', 'MAD', 'TND', 'DZD', 'TRY', 'ILS', 'CAD', 'AUD', 'NZD', 'JPY', 'CNY', 'HKD', 'TWD', 'KRW', 'SGD', 'MYR', 'THB', 'IDR', 'PHP', 'VND', 'INR', 'PKR', 'BDT', 'LKR', 'NPR', 'MVR', 'KZT', 'UZS', 'KGS', 'AZN', 'AMD', 'GEL', 'RUB', 'UAH', 'BYN', 'MDL', 'PLN', 'CZK', 'HUF', 'RON', 'BGN', 'RSD', 'DKK', 'NOK', 'SEK', 'ISK', 'CHF', 'ZAR', 'NGN', 'KES', 'GHS', 'ETB', 'TZS', 'UGX', 'BRL', 'MXN', 'ARS', 'CLP', 'COP', 'PEN', 'ALL', 'BAM', 'MKD', 'MNT', 'MUR', 'TJS', 'XAF', 'XOF', 'ZMW',
];

const Map<String, List<String>> kCurrencyNames = {
  'USD': ['دولار أمريكي', 'US Dollar'],
  'EUR': ['يورو', 'Euro'],
  'GBP': ['جنيه إسترليني', 'Pound Sterling'],
  'AED': ['درهم إماراتي', 'UAE Dirham'],
  'SAR': ['ريال سعودي', 'Saudi Riyal'],
  'EGP': ['جنيه مصري', 'Egyptian Pound'],
  'KWD': ['دينار كويتي', 'Kuwaiti Dinar'],
  'QAR': ['ريال قطري', 'Qatari Riyal'],
  'BHD': ['دينار بحريني', 'Bahraini Dinar'],
  'OMR': ['ريال عماني', 'Omani Rial'],
  'JOD': ['دينار أردني', 'Jordanian Dinar'],
  'IQD': ['دينار عراقي', 'Iraqi Dinar'],
  'LBP': ['ليرة لبنانية', 'Lebanese Pound'],
  'MAD': ['درهم مغربي', 'Moroccan Dirham'],
  'TND': ['دينار تونسي', 'Tunisian Dinar'],
  'DZD': ['دينار جزائري', 'Algerian Dinar'],
  'TRY': ['ليرة تركية', 'Turkish Lira'],
  'ILS': ['شيكل إسرائيلي', 'Israeli Shekel'],
  'CAD': ['دولار كندي', 'Canadian Dollar'],
  'AUD': ['دولار أسترالي', 'Australian Dollar'],
  'NZD': ['دولار نيوزيلندي', 'New Zealand Dollar'],
  'JPY': ['ين ياباني', 'Japanese Yen'],
  'CNY': ['يوان صيني', 'Chinese Yuan'],
  'HKD': ['دولار هونغ كونغ', 'Hong Kong Dollar'],
  'TWD': ['دولار تايواني', 'Taiwan Dollar'],
  'KRW': ['وون كوري', 'South Korean Won'],
  'SGD': ['دولار سنغافوري', 'Singapore Dollar'],
  'MYR': ['رينغيت ماليزي', 'Malaysian Ringgit'],
  'THB': ['بات تايلندي', 'Thai Baht'],
  'IDR': ['روبية إندونيسية', 'Indonesian Rupiah'],
  'PHP': ['بيزو فلبيني', 'Philippine Peso'],
  'VND': ['دونغ فيتنامي', 'Vietnamese Dong'],
  'INR': ['روبية هندية', 'Indian Rupee'],
  'PKR': ['روبية باكستانية', 'Pakistani Rupee'],
  'BDT': ['تاكا بنغلاديشي', 'Bangladeshi Taka'],
  'LKR': ['روبية سريلانكية', 'Sri Lankan Rupee'],
  'NPR': ['روبية نيبالية', 'Nepalese Rupee'],
  'MVR': ['روفيا مالديفية', 'Maldivian Rufiyaa'],
  'KZT': ['تنغي كازاخستاني', 'Kazakhstani Tenge'],
  'UZS': ['سوم أوزبكي', 'Uzbekistani Som'],
  'KGS': ['سوم قرغيزي', 'Kyrgyzstani Som'],
  'AZN': ['مانات أذربيجاني', 'Azerbaijani Manat'],
  'AMD': ['درام أرميني', 'Armenian Dram'],
  'GEL': ['لاري جورجي', 'Georgian Lari'],
  'RUB': ['روبل روسي', 'Russian Ruble'],
  'UAH': ['هريفنيا أوكرانية', 'Ukrainian Hryvnia'],
  'BYN': ['روبل بيلاروسي', 'Belarusian Ruble'],
  'MDL': ['ليو مولدوفي', 'Moldovan Leu'],
  'PLN': ['زلوتي بولندي', 'Polish Zloty'],
  'CZK': ['كرونة تشيكية', 'Czech Koruna'],
  'HUF': ['فورنت مجري', 'Hungarian Forint'],
  'RON': ['ليو روماني', 'Romanian Leu'],
  'BGN': ['ليف بلغاري', 'Bulgarian Lev'],
  'RSD': ['دينار صربي', 'Serbian Dinar'],
  'DKK': ['كرونة دنماركية', 'Danish Krone'],
  'NOK': ['كرونة نرويجية', 'Norwegian Krone'],
  'SEK': ['كرونة سويدية', 'Swedish Krona'],
  'ISK': ['كرونة أيسلندية', 'Icelandic Krona'],
  'CHF': ['فرنك سويسري', 'Swiss Franc'],
  'ZAR': ['راند جنوب أفريقي', 'South African Rand'],
  'NGN': ['نايرا نيجيرية', 'Nigerian Naira'],
  'KES': ['شيلينغ كيني', 'Kenyan Shilling'],
  'GHS': ['سيدي غاني', 'Ghanaian Cedi'],
  'ETB': ['بر إثيوبي', 'Ethiopian Birr'],
  'TZS': ['شيلينغ تنزاني', 'Tanzanian Shilling'],
  'UGX': ['شيلينغ أوغندي', 'Ugandan Shilling'],
  'BRL': ['ريال برازيلي', 'Brazilian Real'],
  'MXN': ['بيزو مكسيكي', 'Mexican Peso'],
  'ARS': ['بيزو أرجنتيني', 'Argentine Peso'],
  'CLP': ['بيزو تشيلي', 'Chilean Peso'],
  'COP': ['بيزو كولومبي', 'Colombian Peso'],
  'PEN': ['سول بيروفي', 'Peruvian Sol'],
  'ALL': ['ليك ألباني', 'Albanian Lek'],
  'BAM': ['مارك البوسنة', 'Bosnia Convertible Mark'],
  'MKD': ['دينار مقدوني', 'Macedonian Denar'],
  'MNT': ['توغروغ منغولي', 'Mongolian Tugrik'],
  'MUR': ['روبية موريشيوسية', 'Mauritian Rupee'],
  'TJS': ['سوموني طاجيكي', 'Tajikistani Somoni'],
  'XAF': ['فرنك وسط أفريقيا', 'Central African CFA Franc'],
  'XOF': ['فرنك غرب أفريقيا', 'West African CFA Franc'],
  'ZMW': ['كواشا زامبي', 'Zambian Kwacha'],
};
