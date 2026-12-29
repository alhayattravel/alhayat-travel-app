class Airport {
  final String code;
  final String type; // airport | city
  final String city;
  final String airport;
  final String country;
  const Airport({required this.code, required this.type, required this.city, required this.airport, required this.country});

  factory Airport.fromJson(Map<String, dynamic> x) {
    final t = x['type'] == 'airport' ? 'airport' : 'city';
    final code = (x['code'] ?? '').toString().toUpperCase();
    final city = (x['city_name'] ?? (t == 'city' ? x['name'] : '') ?? x['name'] ?? '').toString();
    final airport = t == 'airport' ? (x['name'] ?? '').toString() : (x['main_airport_name'] ?? '').toString();
    return Airport(code: code, type: t, city: city, airport: airport, country: (x['country_name'] ?? '').toString());
  }

  Map<String, dynamic> toJson() => {'code': code, 'type': type, 'city': city, 'airport': airport, 'country': country};
  factory Airport.fromMap(Map<String, dynamic> m) =>
      Airport(code: m['code'] ?? '', type: m['type'] ?? 'city', city: m['city'] ?? '', airport: m['airport'] ?? '', country: m['country'] ?? '');

  String get title => city.isNotEmpty ? city : (airport.isNotEmpty ? airport : code);
  String get subtitle => [if (type == 'airport' && airport.isNotEmpty) airport, if (country.isNotEmpty) country].join(' • ');
}

class FlightLeg {
  Airport? from;
  Airport? to;
  DateTime? date;
  FlightLeg({this.from, this.to, this.date});
}

class FlightQuery {
  final String type; // oneway | round | multi
  final List<FlightLeg> legs; // oneway/round: leg[0]
  final DateTime? returnDate;
  final int adults, children, infants;
  final String cabin; // economy | premium | business | first
  const FlightQuery({
    required this.type,
    required this.legs,
    this.returnDate,
    this.adults = 1,
    this.children = 0,
    this.infants = 0,
    this.cabin = 'economy',
  });

  String get origin => legs.first.from!.code;
  String get destination => legs.last.to!.code;
  DateTime get departure => legs.first.date!;
}

class FlightOffer {
  final double price;
  final String airline;
  final String departureAt;
  final String returnAt;
  final int? transfers;
  final int? durationTo;
  final String flightNumber;
  const FlightOffer({
    required this.price,
    required this.airline,
    required this.departureAt,
    required this.returnAt,
    this.transfers,
    this.durationTo,
    this.flightNumber = '',
  });

  factory FlightOffer.fromJson(Map<String, dynamic> x) {
    double p = 0;
    final pr = x['price'] ?? x['value'];
    if (pr is num) p = pr.toDouble();
    if (pr is String) p = double.tryParse(pr) ?? 0;
    int? i(dynamic v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);
    return FlightOffer(
      price: p,
      airline: (x['airline'] ?? '').toString().toUpperCase(),
      departureAt: (x['departure_at'] ?? '').toString(),
      returnAt: (x['return_at'] ?? '').toString(),
      transfers: i(x['transfers']),
      durationTo: i(x['duration_to'] ?? x['duration']),
      flightNumber: (x['flight_number'] ?? '').toString(),
    );
  }

  String get depTime => departureAt.length >= 16 ? departureAt.substring(11, 16) : '';
  String get depDate => departureAt.length >= 10 ? departureAt.substring(0, 10) : '';
  String get retDate => returnAt.length >= 10 ? returnAt.substring(0, 10) : '';
}

class CarOffer {
  final String name, category, supplier, imageUrl, bookUrl;
  final double price;
  final String currency;
  const CarOffer({required this.name, required this.category, required this.supplier, required this.imageUrl, required this.bookUrl, required this.price, required this.currency});

  factory CarOffer.fromJson(Map<String, dynamic> x) => CarOffer(
        name: (x['name'] ?? '').toString(),
        category: (x['category'] ?? '').toString(),
        supplier: (x['supplier'] ?? '').toString(),
        imageUrl: (x['image'] ?? x['image_url'] ?? '').toString(),
        bookUrl: (x['url'] ?? x['book_url'] ?? '').toString(),
        price: (x['price'] is num) ? (x['price'] as num).toDouble() : double.tryParse('${x['price']}') ?? 0,
        currency: (x['currency'] ?? '').toString(),
      );
}
