/// روابط الموقع والشركاء بنفس الصيغ المستخدمة في index.html و results.html.
library;

String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Links {
  static const String marker = '758619';
  static const String trs = '564484';
  static const String stay22Aid = 'alhayattravel';
  static const String discoverCarsId = 'Alhayattravels';
  static const String grcTrack = '4163c9ea20d549248fe6c3d0b-758619';
  static const String whatsapp = '971565710532';
  static const String site = 'https://alhayattravels.com';

  static const Map<String, String> _cls = {'economy': '', 'premium': 'w', 'business': 'c', 'first': 'f'};
  static const Map<String, String> _tc = {'economy': 'Y', 'premium': 'W', 'business': 'C', 'first': 'F'};

  static String _dm(String iso) => iso.substring(8, 10) + iso.substring(5, 7);

  static List<Map<String, dynamic>> legsOf(Map<String, dynamic> m) {
    final l = m['legs'];
    if (l is! List) return [];
    return l.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// كود البحث: ORIGIN+ddMM+DEST[+ddMM]+الفئة+بالغون[أطفال][رضّع].
  static String searchCode(Map<String, dynamic> m) {
    final a = (m['a'] ?? 1) as num, c = (m['c'] ?? 0) as num, i = (m['i'] ?? 0) as num;
    var pax = '$a';
    if (c > 0 || i > 0) pax += '$c';
    if (i > 0) pax += '$i';
    final cls = _cls[m['cls']] ?? '';
    final legs = legsOf(m);
    if (legs.length > 1) {
      var code = '${legs[0]['o']}${_dm('${legs[0]['dep']}')}${legs[0]['d']}';
      for (var k = 1; k < legs.length; k++) {
        final o = legs[k]['o'] == legs[k - 1]['d'] ? '' : '${legs[k]['o']}';
        code += '$o${_dm('${legs[k]['dep']}')}${legs[k]['d']}';
      }
      return '$code$cls$pax';
    }
    final ret = '${m['ret'] ?? ''}';
    return '${m['o']}${_dm('${m['dep']}')}${m['d']}${ret.isEmpty ? '' : _dm(ret)}$cls$pax';
  }

  /// صفحة نتائج الموقع (القائمة الكاملة والفلاتر). الرحلات المتعددة تُفتح كمسار واحد لدى Aviasales كما يفعل الموقع.
  static Uri flightResults(Map<String, dynamic> m, String currency, String lang) {
    final code = searchCode(m);
    final cur = currency.toUpperCase();
    if (legsOf(m).length > 1) {
      return Uri.https('www.aviasales.com', '/search/$code', {'marker': marker, 'trs': trs, 'currency': cur, 'locale': lang});
    }
    final ret = '${m['ret'] ?? ''}';
    return Uri.https('alhayattravels.com', '/results.html', {
      'origin_iata': '${m['o']}',
      'origin_name': '${m['oName'] ?? m['o']}',
      'destination_iata': '${m['d']}',
      'destination_name': '${m['dName'] ?? m['d']}',
      'depart_date': '${m['dep']}',
      if (ret.isNotEmpty) 'return_date': ret,
      'adults': '${m['a'] ?? 1}',
      'children': '${m['c'] ?? 0}',
      'infants': '${m['i'] ?? 0}',
      'trip_class': _tc[m['cls']] ?? 'Y',
      'cabin_ui': '${m['cls'] ?? 'economy'}',
      'currency': cur,
      'locale': lang,
      'language': lang,
      'with_request': 'true',
      if (m['direct'] == true) 'direct': 'true',
      if (cur == 'USD') 'market': 'us',
      'shmarker': marker,
      'trs': trs,
      'flightSearch': code,
    });
  }

  static Uri hotels({
    required String address,
    required DateTime checkin,
    required DateTime checkout,
    required int adults,
    required int children,
    required int rooms,
    required String currency,
    required String lang,
    int stars = 0,
  }) {
    return Uri.https('www.stay22.com', '/embed/gm', {
      'aid': stay22Aid,
      'address': address,
      'checkin': ymd(checkin),
      'checkout': ymd(checkout),
      'adults': '$adults',
      'children': '$children',
      'rooms': '$rooms',
      'currency': currency.toUpperCase(),
      if (lang == 'en' || lang == 'tr') 'ljs': lang,
      'maincolor': 'd4af37',
      'listview': 'true',
      'viewmode': 'all',
      'listviewexpand': 'true',
      if (stars > 0) 'minstarrating': '$stars',
    });
  }

  static Uri getRentacar({required String city, required DateTime from, required DateTime to, required String currency, required String lang}) {
    const path = {'en': 'en-US/car-rental', 'ar': 'ar/car-rental', 'tr': 'tr/arac-kiralama'};
    String f(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    return Uri.https('getrentacar.com', '/${path[lang] ?? path['en']}/widget', {
      'widget_id': '40',
      'track_id': grcTrack,
      'currency': currency.toUpperCase(),
      'pickup[location]': city,
      'pickup[date]': f(from),
      'return[date]': f(to),
    });
  }

  static Uri discoverCars() => Uri.https('www.discovercars.com', '/', {'a_aid': discoverCarsId});

  static Uri wa() => Uri.https('wa.me', '/$whatsapp');
  static Uri sitePage(String lang, String slug) => Uri.parse('$site/$lang/$slug/');
  static Uri siteSection() => Uri.parse('$site/index.html');
}
