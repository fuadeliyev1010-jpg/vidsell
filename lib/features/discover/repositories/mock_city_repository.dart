import 'package:vidsell/features/discover/models/city.dart';
import 'package:vidsell/features/discover/repositories/city_repository.dart';

class MockCityRepository implements CityRepository {
  @override
  Future<List<City>> fetchCities() async => TurkishCityCatalog.cities;

  List<City> fetchCitiesSync() => TurkishCityCatalog.cities;
}
