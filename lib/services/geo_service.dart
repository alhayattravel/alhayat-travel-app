import 'dart:convert';

import 'package:http/http.dart' as http;

/// نتيجة الكشف عن الموقع عبر الـ IP (دولة + مدينة فقط، بدون GPS وبدون صلاحيات).
class GeoInfo {
  final String country; // ISO-2
  final String city;
  final String currency; // قد تكون فارغة
  const GeoInfo(this.country, this.city, this.currency);

  Map<String, dynamic> toJson() => {'c': country, 'city': city, 'cur': currency};
  static GeoInfo? fromJson(Map<String, dynamic> m) {
    final c = (m['c'] ?? '').toString();
    if (c.length != 2) return null;
    return GeoInfo(c, (m['city'] ?? '').toString(), (m['cur'] ?? '').toString());
  }
}

class GeoService {
  /// يجرّب أكثر من مصدر مجاني عبر HTTPS؛ أول نتيجة صالحة تُعتمد. لا يرمي أخطاء.
  static Future<GeoInfo?> detect() async {
    for (final f in [_ipwho, _ipapi]) {
      try {
        final g = await f().timeout(const Duration(seconds: 5));
        if (g != null) return g;
      } catch (_) {}
    }
    return null;
  }

  static Future<GeoInfo?> _ipwho() async {
    final r = await http.get(Uri.parse('https://ipwho.is/?fields=success,country_code,city,currency'));
    if (r.statusCode != 200) return null;
    final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
    if (j['success'] == false) return null;
    final cc = (j['country_code'] ?? '').toString().toUpperCase();
    if (cc.length != 2) return null;
    final cur = j['currency'] is Map ? ((j['currency'] as Map)['code'] ?? '').toString() : '';
    return GeoInfo(cc, (j['city'] ?? '').toString(), cur.toUpperCase());
  }

  static Future<GeoInfo?> _ipapi() async {
    final r = await http.get(Uri.parse('https://ipapi.co/json/'));
    if (r.statusCode != 200) return null;
    final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
    final cc = (j['country_code'] ?? '').toString().toUpperCase();
    if (cc.length != 2) return null;
    return GeoInfo(cc, (j['city'] ?? '').toString(), (j['currency'] ?? '').toString().toUpperCase());
  }
}

/// عملة كل دولة (الأولوية لهذا الجدول، ثم عملة الخدمة).
const Map<String, String> kCountryCurrency = {
  'TR': 'TRY', 'QA': 'QAR', 'IQ': 'IQD', 'EG': 'EGP', 'AE': 'AED', 'SA': 'SAR', 'KW': 'KWD', 'BH': 'BHD', 'OM': 'OMR',
  'JO': 'JOD', 'LB': 'LBP', 'MA': 'MAD', 'TN': 'TND', 'DZ': 'DZD', 'IL': 'ILS', 'GB': 'GBP', 'US': 'USD', 'CA': 'CAD',
  'AU': 'AUD', 'NZ': 'NZD', 'JP': 'JPY', 'CN': 'CNY', 'HK': 'HKD', 'TW': 'TWD', 'KR': 'KRW', 'SG': 'SGD', 'MY': 'MYR',
  'TH': 'THB', 'ID': 'IDR', 'PH': 'PHP', 'VN': 'VND', 'IN': 'INR', 'PK': 'PKR', 'BD': 'BDT', 'LK': 'LKR', 'NP': 'NPR',
  'MV': 'MVR', 'KZ': 'KZT', 'UZ': 'UZS', 'KG': 'KGS', 'AZ': 'AZN', 'AM': 'AMD', 'GE': 'GEL', 'RU': 'RUB', 'UA': 'UAH',
  'BY': 'BYN', 'MD': 'MDL', 'PL': 'PLN', 'CZ': 'CZK', 'HU': 'HUF', 'RO': 'RON', 'BG': 'BGN', 'RS': 'RSD', 'DK': 'DKK',
  'NO': 'NOK', 'SE': 'SEK', 'IS': 'ISK', 'CH': 'CHF', 'ZA': 'ZAR', 'NG': 'NGN', 'KE': 'KES', 'GH': 'GHS', 'ET': 'ETB',
  'TZ': 'TZS', 'UG': 'UGX', 'BR': 'BRL', 'MX': 'MXN', 'AR': 'ARS', 'CL': 'CLP', 'CO': 'COP', 'PE': 'PEN', 'AL': 'ALL',
  'BA': 'BAM', 'MK': 'MKD', 'MN': 'MNT', 'MU': 'MUR', 'TJ': 'TJS',
  'DE': 'EUR', 'FR': 'EUR', 'ES': 'EUR', 'IT': 'EUR', 'NL': 'EUR', 'BE': 'EUR', 'AT': 'EUR', 'PT': 'EUR', 'GR': 'EUR',
  'IE': 'EUR', 'FI': 'EUR', 'LU': 'EUR', 'SK': 'EUR', 'SI': 'EUR', 'EE': 'EUR', 'LV': 'EUR', 'LT': 'EUR', 'CY': 'EUR',
  'MT': 'EUR', 'HR': 'EUR',
  // دول بلا عملة مدعومة في القائمة → دولار
  'SY': 'USD', 'YE': 'USD', 'LY': 'USD', 'SD': 'USD', 'PS': 'ILS',
};

/// مدن لا يعطيها الـ IP بنفس الاسم أو لها مطار رئيسي معروف.
const Map<String, String> kCityAlias = {
  'alexandria': 'HBE', 'giza': 'CAI', 'cairo': 'CAI', 'istanbul': 'IST', 'baghdad': 'BGW', 'doha': 'DOH',
  'dubai': 'DXB', 'sharjah': 'DXB', 'ajman': 'DXB', 'abu dhabi': 'AUH', 'riyadh': 'RUH', 'jeddah': 'JED',
  'kuwait city': 'KWI', 'manama': 'BAH', 'muscat': 'MCT', 'amman': 'AMM', 'beirut': 'BEY', 'erbil': 'EBL',
  'basra': 'BSR', 'sulaymaniyah': 'ISU', 'casablanca': 'CAS', 'tunis': 'TUN', 'algiers': 'ALG',
};
