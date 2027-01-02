import '../site_data.dart';

/// وجهات مرشحة إضافية: لا يظهر منها إلا ما يعيد له الخادم رحلات وأسعاراً فعلية.
const List<Country> kExtraCountries = [
  Country('US', '🇺🇸', 'الولايات المتحدة', 'United States', 'ABD', [
    City('NYC', 'New_York_City', 'نيويورك', 'New York', 'New York'),
    City('LAX', 'Los_Angeles', 'لوس أنجلوس', 'Los Angeles', 'Los Angeles'),
    City('MIA', 'Miami', 'ميامي', 'Miami', 'Miami'),
    City('CHI', 'Chicago', 'شيكاغو', 'Chicago', 'Chicago'),
    City('WAS', 'Washington,_D.C.', 'واشنطن', 'Washington', 'Washington'),
    City('SFO', 'San_Francisco', 'سان فرانسيسكو', 'San Francisco', 'San Francisco'),
  ]),
  Country('CA', '🇨🇦', 'كندا', 'Canada', 'Kanada', [
    City('YTO', 'Toronto', 'تورونتو', 'Toronto', 'Toronto'),
    City('YMQ', 'Montreal', 'مونتريال', 'Montreal', 'Montreal'),
    City('YVR', 'Vancouver', 'فانكوفر', 'Vancouver', 'Vancouver'),
  ]),
  Country('NL', '🇳🇱', 'هولندا', 'Netherlands', 'Hollanda', [
    City('AMS', 'Amsterdam', 'أمستردام', 'Amsterdam', 'Amsterdam'),
  ]),
  Country('BE', '🇧🇪', 'بلجيكا', 'Belgium', 'Belçika', [
    City('BRU', 'Brussels', 'بروكسل', 'Brussels', 'Brüksel'),
  ]),
  Country('CH', '🇨🇭', 'سويسرا', 'Switzerland', 'İsviçre', [
    City('ZRH', 'Zürich', 'زيورخ', 'Zurich', 'Zürih'),
    City('GVA', 'Geneva', 'جنيف', 'Geneva', 'Cenevre'),
  ]),
  Country('AT', '🇦🇹', 'النمسا', 'Austria', 'Avusturya', [
    City('VIE', 'Vienna', 'فيينا', 'Vienna', 'Viyana'),
    City('SZG', 'Salzburg', 'سالزبورغ', 'Salzburg', 'Salzburg'),
  ]),
  Country('CZ', '🇨🇿', 'التشيك', 'Czechia', 'Çekya', [
    City('PRG', 'Prague', 'براغ', 'Prague', 'Prag'),
  ]),
  Country('HU', '🇭🇺', 'المجر', 'Hungary', 'Macaristan', [
    City('BUD', 'Budapest', 'بودابست', 'Budapest', 'Budapeşte'),
  ]),
  Country('PL', '🇵🇱', 'بولندا', 'Poland', 'Polonya', [
    City('WAW', 'Warsaw', 'وارسو', 'Warsaw', 'Varşova'),
    City('KRK', 'Kraków', 'كراكوف', 'Krakow', 'Krakov'),
  ]),
  Country('PT', '🇵🇹', 'البرتغال', 'Portugal', 'Portekiz', [
    City('LIS', 'Lisbon', 'لشبونة', 'Lisbon', 'Lizbon'),
    City('OPO', 'Porto', 'بورتو', 'Porto', 'Porto'),
  ]),
  Country('IE', '🇮🇪', 'أيرلندا', 'Ireland', 'İrlanda', [
    City('DUB', 'Dublin', 'دبلن', 'Dublin', 'Dublin'),
  ]),
  Country('DK', '🇩🇰', 'الدنمارك', 'Denmark', 'Danimarka', [
    City('CPH', 'Copenhagen', 'كوبنهاغن', 'Copenhagen', 'Kopenhag'),
  ]),
  Country('SE', '🇸🇪', 'السويد', 'Sweden', 'İsveç', [
    City('STO', 'Stockholm', 'ستوكهولم', 'Stockholm', 'Stockholm'),
  ]),
  Country('NO', '🇳🇴', 'النرويج', 'Norway', 'Norveç', [
    City('OSL', 'Oslo', 'أوسلو', 'Oslo', 'Oslo'),
  ]),
  Country('FI', '🇫🇮', 'فنلندا', 'Finland', 'Finlandiya', [
    City('HEL', 'Helsinki', 'هلسنكي', 'Helsinki', 'Helsinki'),
  ]),
  Country('RO', '🇷🇴', 'رومانيا', 'Romania', 'Romanya', [
    City('BUH', 'Bucharest', 'بوخارست', 'Bucharest', 'Bükreş'),
  ]),
  Country('BG', '🇧🇬', 'بلغاريا', 'Bulgaria', 'Bulgaristan', [
    City('SOF', 'Sofia', 'صوفيا', 'Sofia', 'Sofya'),
  ]),
  Country('RS', '🇷🇸', 'صربيا', 'Serbia', 'Sırbistan', [
    City('BEG', 'Belgrade', 'بلغراد', 'Belgrade', 'Belgrad'),
  ]),
  Country('HR', '🇭🇷', 'كرواتيا', 'Croatia', 'Hırvatistan', [
    City('ZAG', 'Zagreb', 'زغرب', 'Zagreb', 'Zagreb'),
    City('DBV', 'Dubrovnik', 'دوبروفنيك', 'Dubrovnik', 'Dubrovnik'),
  ]),
  Country('AL', '🇦🇱', 'ألبانيا', 'Albania', 'Arnavutluk', [
    City('TIA', 'Tirana', 'تيرانا', 'Tirana', 'Tiran'),
  ]),
  Country('CY', '🇨🇾', 'قبرص', 'Cyprus', 'Kıbrıs', [
    City('LCA', 'Larnaca', 'لارنكا', 'Larnaca', 'Larnaka'),
  ]),
  Country('MT', '🇲🇹', 'مالطا', 'Malta', 'Malta', [
    City('MLA', 'Valletta', 'فاليتا', 'Valletta', 'Valletta'),
  ]),
  Country('RU', '🇷🇺', 'روسيا', 'Russia', 'Rusya', [
    City('MOW', 'Moscow', 'موسكو', 'Moscow', 'Moskova'),
    City('LED', 'Saint_Petersburg', 'سانت بطرسبرغ', 'Saint Petersburg', 'St. Petersburg'),
  ]),
  Country('AM', '🇦🇲', 'أرمينيا', 'Armenia', 'Ermenistan', [
    City('EVN', 'Yerevan', 'يريفان', 'Yerevan', 'Erivan'),
  ]),
  Country('KZ', '🇰🇿', 'كازاخستان', 'Kazakhstan', 'Kazakistan', [
    City('ALA', 'Almaty', 'ألماتي', 'Almaty', 'Almatı'),
    City('NQZ', 'Astana', 'أستانا', 'Astana', 'Astana'),
  ]),
  Country('KG', '🇰🇬', 'قيرغيزستان', 'Kyrgyzstan', 'Kırgızistan', [
    City('FRU', 'Bishkek', 'بيشكك', 'Bishkek', 'Bişkek'),
  ]),
  Country('JP', '🇯🇵', 'اليابان', 'Japan', 'Japonya', [
    City('TYO', 'Tokyo', 'طوكيو', 'Tokyo', 'Tokyo'),
    City('OSA', 'Osaka', 'أوساكا', 'Osaka', 'Osaka'),
  ]),
  Country('KR', '🇰🇷', 'كوريا الجنوبية', 'South Korea', 'Güney Kore', [
    City('SEL', 'Seoul', 'سيول', 'Seoul', 'Seul'),
  ]),
  Country('CN', '🇨🇳', 'الصين', 'China', 'Çin', [
    City('BJS', 'Beijing', 'بكين', 'Beijing', 'Pekin'),
    City('SHA', 'Shanghai', 'شنغهاي', 'Shanghai', 'Şanghay'),
    City('CAN', 'Guangzhou', 'غوانزو', 'Guangzhou', 'Guangzhou'),
  ]),
  Country('HK', '🇭🇰', 'هونغ كونغ', 'Hong Kong', 'Hong Kong', [
    City('HKG', 'Hong_Kong', 'هونغ كونغ', 'Hong Kong', 'Hong Kong'),
  ]),
  Country('SG', '🇸🇬', 'سنغافورة', 'Singapore', 'Singapur', [
    City('SIN', 'Singapore', 'سنغافورة', 'Singapore', 'Singapur'),
  ]),
  Country('ID', '🇮🇩', 'إندونيسيا', 'Indonesia', 'Endonezya', [
    City('DPS', 'Bali', 'بالي', 'Bali', 'Bali'),
    City('JKT', 'Jakarta', 'جاكرتا', 'Jakarta', 'Cakarta'),
  ]),
  Country('VN', '🇻🇳', 'فيتنام', 'Vietnam', 'Vietnam', [
    City('HAN', 'Hanoi', 'هانوي', 'Hanoi', 'Hanoi'),
    City('SGN', 'Ho_Chi_Minh_City', 'هو تشي منه', 'Ho Chi Minh City', 'Ho Chi Minh'),
  ]),
  Country('PH', '🇵🇭', 'الفلبين', 'Philippines', 'Filipinler', [
    City('MNL', 'Manila', 'مانيلا', 'Manila', 'Manila'),
    City('CEB', 'Cebu', 'سيبو', 'Cebu', 'Cebu'),
  ]),
  Country('LK', '🇱🇰', 'سريلانكا', 'Sri Lanka', 'Sri Lanka', [
    City('CMB', 'Colombo', 'كولومبو', 'Colombo', 'Kolombo'),
  ]),
  Country('NP', '🇳🇵', 'نيبال', 'Nepal', 'Nepal', [
    City('KTM', 'Kathmandu', 'كاتماندو', 'Kathmandu', 'Katmandu'),
  ]),
  Country('PK', '🇵🇰', 'باكستان', 'Pakistan', 'Pakistan', [
    City('KHI', 'Karachi', 'كراتشي', 'Karachi', 'Karaçi'),
    City('LHE', 'Lahore', 'لاهور', 'Lahore', 'Lahor'),
    City('ISB', 'Islamabad', 'إسلام آباد', 'Islamabad', 'İslamabad'),
  ]),
  Country('BD', '🇧🇩', 'بنغلاديش', 'Bangladesh', 'Bangladeş', [
    City('DAC', 'Dhaka', 'دكا', 'Dhaka', 'Dakka'),
  ]),
  Country('IQ', '🇮🇶', 'العراق', 'Iraq', 'Irak', [
    City('BGW', 'Baghdad', 'بغداد', 'Baghdad', 'Bağdat'),
    City('EBL', 'Erbil', 'أربيل', 'Erbil', 'Erbil'),
    City('BSR', 'Basra', 'البصرة', 'Basra', 'Basra'),
  ]),
  Country('KW', '🇰🇼', 'الكويت', 'Kuwait', 'Kuveyt', [
    City('KWI', 'Kuwait_City', 'الكويت', 'Kuwait City', 'Kuveyt'),
  ]),
  Country('QA', '🇶🇦', 'قطر', 'Qatar', 'Katar', [
    City('DOH', 'Doha', 'الدوحة', 'Doha', 'Doha'),
  ]),
  Country('BH', '🇧🇭', 'البحرين', 'Bahrain', 'Bahreyn', [
    City('BAH', 'Manama', 'المنامة', 'Manama', 'Manama'),
  ]),
  Country('EG', '🇪🇬', 'مصر', 'Egypt', 'Mısır', [
    City('SSH', 'Sharm_El_Sheikh', 'شرم الشيخ', 'Sharm El Sheikh', 'Şarm El-Şeyh'),
    City('HRG', 'Hurghada', 'الغردقة', 'Hurghada', 'Hurgada'),
    City('HBE', 'Alexandria', 'الإسكندرية', 'Alexandria', 'İskenderiye'),
  ]),
  Country('TN', '🇹🇳', 'تونس', 'Tunisia', 'Tunus', [
    City('TUN', 'Tunis', 'تونس', 'Tunis', 'Tunus'),
  ]),
  Country('DZ', '🇩🇿', 'الجزائر', 'Algeria', 'Cezayir', [
    City('ALG', 'Algiers', 'الجزائر', 'Algiers', 'Cezayir'),
  ]),
  Country('ET', '🇪🇹', 'إثيوبيا', 'Ethiopia', 'Etiyopya', [
    City('ADD', 'Addis_Ababa', 'أديس أبابا', 'Addis Ababa', 'Addis Ababa'),
  ]),
  Country('KE', '🇰🇪', 'كينيا', 'Kenya', 'Kenya', [
    City('NBO', 'Nairobi', 'نيروبي', 'Nairobi', 'Nairobi'),
  ]),
  Country('TZ', '🇹🇿', 'تنزانيا', 'Tanzania', 'Tanzanya', [
    City('ZNZ', 'Zanzibar', 'زنجبار', 'Zanzibar', 'Zanzibar'),
    City('DAR', 'Dar_es_Salaam', 'دار السلام', 'Dar es Salaam', 'Darüsselam'),
  ]),
  Country('ZA', '🇿🇦', 'جنوب أفريقيا', 'South Africa', 'Güney Afrika', [
    City('JNB', 'Johannesburg', 'جوهانسبرغ', 'Johannesburg', 'Johannesburg'),
    City('CPT', 'Cape_Town', 'كيب تاون', 'Cape Town', 'Cape Town'),
  ]),
  Country('MU', '🇲🇺', 'موريشيوس', 'Mauritius', 'Mauritius', [
    City('MRU', 'Port_Louis', 'موريشيوس', 'Mauritius', 'Mauritius'),
  ]),
  Country('SC', '🇸🇨', 'سيشل', 'Seychelles', 'Seyşeller', [
    City('SEZ', 'Mahé,_Seychelles', 'سيشل', 'Mahé', 'Mahé'),
  ]),
  Country('AU', '🇦🇺', 'أستراليا', 'Australia', 'Avustralya', [
    City('SYD', 'Sydney', 'سيدني', 'Sydney', 'Sidney'),
    City('MEL', 'Melbourne', 'ملبورن', 'Melbourne', 'Melbourne'),
  ]),
  Country('BR', '🇧🇷', 'البرازيل', 'Brazil', 'Brezilya', [
    City('SAO', 'São_Paulo', 'ساو باولو', 'São Paulo', 'São Paulo'),
    City('RIO', 'Rio_de_Janeiro', 'ريو دي جانيرو', 'Rio de Janeiro', 'Rio de Janeiro'),
  ]),
  Country('MX', '🇲🇽', 'المكسيك', 'Mexico', 'Meksika', [
    City('MEX', 'Mexico_City', 'مكسيكو سيتي', 'Mexico City', 'Meksiko'),
    City('CUN', 'Cancún', 'كانكون', 'Cancún', 'Cancún'),
  ]),
  Country('AR', '🇦🇷', 'الأرجنتين', 'Argentina', 'Arjantin', [
    City('BUE', 'Buenos_Aires', 'بوينس آيرس', 'Buenos Aires', 'Buenos Aires'),
  ]),
];
