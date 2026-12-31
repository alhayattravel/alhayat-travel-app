/// نماذج محرك السيارات (Worker: /api/cars/*).
class CarLoc {
  CarLoc({required this.name, this.sub = '', this.type = 'city', required this.loc, this.iata = ''});
  final String name, sub, type, iata;
  final Map<String, dynamic> loc; // location_id | iata | lat,lng

  String get emoji => type == 'airport' ? '✈️' : (type == 'station' ? '🚉' : '🏢');

  Map<String, dynamic> toJson() => {'name': name, 'sub': sub, 'type': type, 'loc': loc, 'iata': iata};
  factory CarLoc.fromJson(Map<String, dynamic> m) => CarLoc(
        name: '${m['name'] ?? ''}',
        sub: '${m['sub'] ?? ''}',
        type: '${m['type'] ?? 'city'}',
        loc: Map<String, dynamic>.from(m['loc'] as Map),
        iata: '${m['iata'] ?? ''}',
      );

  /// من رد /api/cars/locations.
  factory CarLoc.fromApi(Map<String, dynamic> x, String lang) {
    final type = '${x['type'] ?? ''}'.toLowerCase();
    final iata = '${x['iata'] ?? ''}'.toUpperCase();
    final Map<String, dynamic> loc;
    if (x['location_id'] != null) {
      loc = {'location_id': x['location_id']};
    } else if (iata.isNotEmpty) {
      loc = {'iata': iata};
    } else {
      loc = {'lat': x['lat'], 'lng': x['lng']};
    }
    final isAirport = type.contains('airport') || (iata.isNotEmpty && !RegExp('city|town|region').hasMatch(type));
    final t = isAirport ? 'airport' : (RegExp('train|rail|station').hasMatch(type) ? 'station' : 'city');
    final sub = ['${x['region'] ?? ''}', '${x['country'] ?? ''}'].where((e) => e.isNotEmpty).join(lang == 'ar' ? '، ' : ', ');
    return CarLoc(name: '${x['place'] ?? ''}', sub: sub, type: t, loc: loc, iata: iata);
  }
}

class CarGeo {
  const CarGeo(this.country, this.city);
  final String country, city;
}

class CarLocResult {
  CarLocResult(this.geo, this.results);
  final CarGeo geo;
  final List<CarLoc> results;
}

num? _n(dynamic v) => v == null ? null : (v is num ? v : num.tryParse('$v'));
bool _b(dynamic v) => v == true || v == 1 || v == 'true';

class CarOffer {
  CarOffer({
    required this.id, required this.name, required this.sipp, required this.image, required this.category,
    this.bags, this.seats, this.transmission = '', this.fuel = '', this.ac, required this.total, required this.currency,
    this.payLater, required this.supplier, required this.logo, this.rating, required this.address, required this.locType,
    required this.unlimited, required this.freeCancel, required this.depositFree, required this.instant, required this.pickup,
    required this.url,
  });
  final String id, name, sipp, image, category, transmission, fuel, currency, supplier, logo, address, locType, pickup, url;
  final num? bags, seats, payLater, rating;
  final bool? ac;
  final double total;
  final bool unlimited, freeCancel, depositFree, instant;
  late final String kind = _kind();
  late final String pick = _pick();
  double score = 0;

  String get key => '$name|$sipp'.toLowerCase();

  factory CarOffer.fromJson(Map<String, dynamic> j) {
    final car = Map<String, dynamic>.from((j['car'] as Map?) ?? const {});
    final pr = Map<String, dynamic>.from((j['price'] as Map?) ?? const {});
    final sp = Map<String, dynamic>.from((j['supplier'] as Map?) ?? const {});
    final mil = Map<String, dynamic>.from((j['mileage'] as Map?) ?? const {});
    final can = Map<String, dynamic>.from((j['cancellation'] as Map?) ?? const {});
    final pk = j['pickup'];
    final pickup = pk is Map ? '${pk['name'] ?? pk['address'] ?? ''}' : (pk is String ? pk : '');
    final canTxt = '${can['type'] ?? ''} ${can['details'] ?? ''}'.toLowerCase();
    return CarOffer(
      id: '${j['offer_id'] ?? ''}',
      name: '${car['name'] ?? ''}',
      sipp: '${car['sipp'] ?? ''}',
      image: '${car['image'] ?? ''}',
      category: '${car['category'] ?? ''}',
      bags: _n(car['bags']),
      seats: _n(car['seats']),
      transmission: '${car['transmission'] ?? ''}'.toLowerCase(),
      fuel: '${car['fuel'] ?? ''}',
      ac: car['air_conditioning'] == null ? null : _b(car['air_conditioning']),
      total: (_n(pr['total']) ?? 0).toDouble(),
      currency: '${pr['currency'] ?? ''}'.toUpperCase(),
      payLater: _n(pr['pay_later']),
      supplier: '${sp['name'] ?? ''}',
      logo: '${sp['logo'] ?? ''}',
      rating: _n(sp['rating']),
      address: '${sp['address'] ?? ''}',
      locType: '${sp['location_type'] ?? ''}'.toLowerCase(),
      unlimited: _b(mil['unlimited']),
      freeCancel: canTxt.contains('free'),
      depositFree: _b(j['deposit_free']),
      instant: _b(j['instant_confirmation']),
      pickup: pickup,
      url: '${(j['url'] is Map ? (j['url'] as Map)['web'] : '') ?? ''}',
    );
  }

  String _kind() {
    final s = sipp.toUpperCase();
    final c = '$category $name'.toLowerCase();
    final f = s.isNotEmpty ? s[0] : '';
    final t = s.length > 1 ? s[1] : '';
    if (RegExp('suv|4x4|crossover|jeep').hasMatch(c) || (t.isNotEmpty && 'FJG'.contains(t))) return 'suv';
    if (t.isNotEmpty && 'VM'.contains(t)) return 'people';
    if (t == 'K' || t == 'P' || t == 'Q' || RegExp('van|pickup|truck').hasMatch(c)) return 'van';
    if (f == 'L' || f == 'P' || RegExp('luxury|premium').hasMatch(c)) return 'lux';
    if ((f.isNotEmpty && 'ME'.contains(f)) || RegExp('mini|economy').hasMatch(c)) return 'small';
    if ((f.isNotEmpty && 'CIS'.contains(f)) || RegExp('compact|intermediate|standard|medium').hasMatch(c)) return 'medium';
    if (f == 'F' || RegExp('full|large').hasMatch(c)) return 'large';
    return 'medium';
  }

  String _pick() {
    final s = '$locType $pickup'.toLowerCase();
    if (RegExp('shuttle|bus').hasMatch(s)) return 'shuttle';
    if (RegExp('meet|greet').hasMatch(s)) return 'meet';
    if (RegExp('terminal|airport').hasMatch(s)) return 'term';
    return '';
  }

  bool get isAuto => transmission.contains('auto');
}

class CarSearch {
  CarSearch({required this.pu, this.dof, required this.from, required this.to, this.pt = '10:00', this.dt = '10:00', this.age = 30, this.fallbackTerm});
  final CarLoc pu;
  final CarLoc? dof;
  final DateTime from, to;
  final String pt, dt;
  final int age;
  /// عند القدوم من نتائج الطيران: اسم المدينة للبحث الاحتياطي إن لم يُرجع رمز IATA سيارات.
  final String? fallbackTerm;

  static String _d(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> body(String currency, {Map<String, dynamic>? puLoc}) => {
        'driver': {'age': age},
        'currency': currency.toUpperCase(),
        'pickup_at': '${_d(from)}T$pt',
        'pickup_location': puLoc ?? pu.loc,
        'dropoff_at': '${_d(to)}T$dt',
        if (dof != null) 'dropoff_location': dof!.loc,
      };
}
