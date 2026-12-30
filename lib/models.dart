class Airport {
  final String code;
  final String type; // airport | city
  final String city;
  final String airport;
  final String country;
  const Airport({required this.code, this.type = 'city', this.city = '', this.airport = '', this.country = ''});

  factory Airport.fromJson(Map<String, dynamic> x) {
    final t = x['type'] == 'airport' ? 'airport' : 'city';
    return Airport(
      code: (x['code'] ?? '').toString().toUpperCase(),
      type: t,
      city: (x['city_name'] ?? (t == 'city' ? x['name'] : null) ?? x['name'] ?? '').toString(),
      airport: (t == 'airport' ? x['name'] ?? '' : x['main_airport_name'] ?? '').toString(),
      country: (x['country_name'] ?? '').toString(),
    );
  }

  factory Airport.fromMap(Map<String, dynamic> m) => Airport(
        code: '${m['code'] ?? ''}',
        type: '${m['type'] ?? 'city'}',
        city: '${m['city'] ?? ''}',
        airport: '${m['airport'] ?? ''}',
        country: '${m['country'] ?? ''}',
      );

  Map<String, dynamic> toJson() => {'code': code, 'type': type, 'city': city, 'airport': airport, 'country': country};

  String get title => city.isNotEmpty ? city : (airport.isNotEmpty ? airport : code);
  String get subtitle => [if (type == 'airport' && airport.isNotEmpty) airport, if (country.isNotEmpty) country].join(' • ');
}

/// عرض رحلة من الـ Worker (/flights).
class FlightOffer {
  final String origin, destination, originAirport, destinationAirport, airline, flightNumber, departureAt, returnAt, book;
  final double price;
  final int transfers, returnTransfers, duration, durationTo, durationBack;

  const FlightOffer({
    required this.origin,
    required this.destination,
    required this.originAirport,
    required this.destinationAirport,
    required this.airline,
    required this.flightNumber,
    required this.departureAt,
    required this.returnAt,
    required this.book,
    required this.price,
    required this.transfers,
    required this.returnTransfers,
    required this.duration,
    required this.durationTo,
    required this.durationBack,
  });

  static int _i(dynamic v) => v is num ? v.round() : (int.tryParse('$v') ?? 0);

  factory FlightOffer.fromJson(Map<String, dynamic> j) {
    final dur = _i(j['duration']);
    final to = _i(j['duration_to']);
    return FlightOffer(
      origin: '${j['origin'] ?? ''}',
      destination: '${j['destination'] ?? ''}',
      originAirport: '${j['origin_airport'] ?? ''}',
      destinationAirport: '${j['destination_airport'] ?? ''}',
      airline: '${j['airline'] ?? ''}',
      flightNumber: '${j['flight_number'] ?? ''}',
      departureAt: '${j['departure_at'] ?? ''}',
      returnAt: '${j['return_at'] ?? ''}',
      book: '${j['book'] ?? ''}',
      price: j['price'] is num ? (j['price'] as num).toDouble() : (double.tryParse('${j['price']}') ?? 0),
      transfers: _i(j['transfers']),
      returnTransfers: _i(j['return_transfers']),
      duration: dur,
      durationTo: to > 0 ? to : dur,
      durationBack: _i(j['duration_back']),
    );
  }

  bool get roundTrip => returnAt.isNotEmpty && returnAt != 'null';
  int get totalStops => transfers + (roundTrip ? returnTransfers : 0);
}

/// نتيجة فندق/سيارة عامة إن وفّر الـ Worker مساراً لها مستقبلاً.
class ListingOffer {
  final String title, subtitle, image, link;
  final double price;
  final double stars;
  const ListingOffer({required this.title, this.subtitle = '', this.image = '', this.link = '', this.price = 0, this.stars = 0});

  factory ListingOffer.fromJson(Map<String, dynamic> j) => ListingOffer(
        title: '${j['name'] ?? j['title'] ?? j['hotel_name'] ?? j['model'] ?? ''}',
        subtitle: '${j['address'] ?? j['location'] ?? j['category'] ?? j['supplier'] ?? ''}',
        image: '${j['image'] ?? j['photo'] ?? j['thumbnail'] ?? ''}',
        link: '${j['book'] ?? j['link'] ?? j['url'] ?? ''}',
        price: j['price'] is num ? (j['price'] as num).toDouble() : (double.tryParse('${j['price'] ?? j['price_from'] ?? ''}') ?? 0),
        stars: j['stars'] is num ? (j['stars'] as num).toDouble() : (double.tryParse('${j['stars'] ?? j['rating'] ?? ''}') ?? 0),
      );
}
