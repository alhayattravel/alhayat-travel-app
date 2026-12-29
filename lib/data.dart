import 'models.dart';

class Destination {
  final String code, flag, ar, en, tr;
  const Destination(this.code, this.flag, this.ar, this.en, this.tr);
  String name(String lang) => lang == 'ar' ? ar : (lang == 'tr' ? tr : en);
  Airport get airport => Airport(code: code, type: 'city', city: en, airport: '', country: '');
  Airport airportFor(String lang) => Airport(code: code, type: 'city', city: name(lang), airport: '', country: '');
}

/// وجهات مقترحة (بلا أي أسعار ثابتة — الأسعار تُجلب حيّة من الـ Worker).
const List<Destination> kDestinations = [
  Destination('IST', '🇹🇷', 'إسطنبول', 'Istanbul', 'İstanbul'),
  Destination('AYT', '🇹🇷', 'أنطاليا', 'Antalya', 'Antalya'),
  Destination('TZX', '🇹🇷', 'طرابزون', 'Trabzon', 'Trabzon'),
  Destination('CAI', '🇪🇬', 'القاهرة', 'Cairo', 'Kahire'),
  Destination('LON', '🇬🇧', 'لندن', 'London', 'Londra'),
  Destination('PAR', '🇫🇷', 'باريس', 'Paris', 'Paris'),
  Destination('ROM', '🇮🇹', 'روما', 'Rome', 'Roma'),
  Destination('BKK', '🇹🇭', 'بانكوك', 'Bangkok', 'Bangkok'),
  Destination('HKT', '🇹🇭', 'بوكيت', 'Phuket', 'Phuket'),
  Destination('KUL', '🇲🇾', 'كوالالمبور', 'Kuala Lumpur', 'Kuala Lumpur'),
  Destination('TBS', '🇬🇪', 'تبليسي', 'Tbilisi', 'Tiflis'),
  Destination('BUS', '🇬🇪', 'باتومي', 'Batumi', 'Batum'),
  Destination('DXB', '🇦🇪', 'دبي', 'Dubai', 'Dubai'),
  Destination('JED', '🇸🇦', 'جدة', 'Jeddah', 'Cidde'),
  Destination('MLE', '🇲🇻', 'ماليه', 'Malé', 'Male'),
  Destination('BCN', '🇪🇸', 'برشلونة', 'Barcelona', 'Barselona'),
];

Airport defaultOrigin(String lang) => const Destination('DXB', '🇦🇪', 'دبي', 'Dubai', 'Dubai').airportFor(lang);
