import 'package:vidsell/features/discover/models/city.dart';

abstract interface class CityRepository {
  Future<List<City>> fetchCities();
}

class TurkishCityRepository implements CityRepository {
  const TurkishCityRepository();

  @override
  Future<List<City>> fetchCities() async => TurkishCityCatalog.cities;
}
