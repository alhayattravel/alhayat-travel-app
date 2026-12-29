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
