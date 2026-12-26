import 'package:vidsell/core/data/turkey_cities.dart';
import 'package:vidsell/l10n/app_localizations.dart';

class City {
  const City({required this.id, required this.name});

  final String id;
  final String name;
}

class TurkishCityCatalog {
  TurkishCityCatalog._();

  static const names = turkeyCities;

  static final List<City> cities = List.unmodifiable(
    names.map((name) => City(id: normalize(name), name: name)),
  );

  static String normalize(String value) => normalizeTurkishCity(value);

  static City? find(String value) {
    final normalized = normalize(value);
    for (final city in cities) {
      if (normalize(city.name) == normalized) return city;
    }
    return null;
  }
}

extension CityLocalization on City {
  String localizedName(AppLocalizations l10n) => switch (id) {
    'istanbul' => l10n.cityIstanbul,
    _ => name,
  };
}
