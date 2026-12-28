import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/features/discover/models/city.dart';

abstract interface class CityRepository {
  Future<List<City>> fetchCities();
}

class TurkishCityRepository implements CityRepository {
  const TurkishCityRepository();

  @override
  Future<List<City>> fetchCities() async => TurkishCityCatalog.cities;
}

// Prioritize cities with active listings without excluding the first seller
// in a province. Keep the local spelling and identifiers used by the geocoder.
class ApiCityRepository implements CityRepository {
  ApiCityRepository(this.client);
  final ApiClient client;
  Future<List<City>>? _pending;

  @override
  Future<List<City>> fetchCities() =>
      _pending ??= _fetch().whenComplete(() => _pending = null);

  Future<List<City>> _fetch() async {
    final cities = <String, City>{};
    try {
      final data = await client
          .get('/products/cities')
          .timeout(const Duration(seconds: 4));
      if (data is List) {
        for (final name in data.whereType<String>()) {
          final city = TurkishCityCatalog.find(name);
          if (city != null) cities[city.id] = city;
        }
      }
    } catch (_) {
      return TurkishCityCatalog.cities;
    }
    for (final city in TurkishCityCatalog.cities) {
      cities[city.id] = city;
    }
    return cities.values.toList();
  }
}
