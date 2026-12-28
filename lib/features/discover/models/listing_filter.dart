import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/enums/product_condition.dart';
import 'package:vidsell/features/discover/models/category_item.dart';
import 'package:vidsell/models/enums/seller_type.dart';

enum SortOption { recommended, lowestPrice, highestPrice, newest }

class ListingFilter {
  const ListingFilter({
    this.categoryId,
    this.categoryName,
    this.subcategoryId,
    this.subcategoryName,
    this.cityId,
    this.cityName,
    this.brand,
    this.model,
    this.color,
    this.storage,
    this.condition,
    this.minPrice,
    this.maxPrice,
    this.sort = SortOption.recommended,
    this.sellerType,
  });

  final String? categoryId;
  final String? categoryName;
  final String? subcategoryId;
  final String? subcategoryName;
  final String? cityId;
  final String? cityName;
  final String? brand, model, color, storage;
  final ProductCondition? condition;
  final double? minPrice;
  final double? maxPrice;
  final SortOption sort;
  final SellerType? sellerType;

  Map<String, dynamic> get productParameters => {
    'minPrice': ?minPrice,
    'maxPrice': ?maxPrice,
    'brand': ?brand,
    'modelName': ?model,
    'color': ?color,
    'storage': ?storage,
    'condition': ?condition?.code,
    'sort': ?switch (sort) {
      SortOption.lowestPrice => 'price,asc',
      SortOption.highestPrice => 'price,desc',
      SortOption.newest => 'createdAt,desc',
      SortOption.recommended => null,
    },
  };

  List<Product> apply(Iterable<Product> products, {bool matchCategory = true}) {
    bool contains(String value, String? query) =>
        query == null || value.toLowerCase().contains(query.toLowerCase());
    final categoryCode =
        CategoryItem.categories
            .where((c) => c.id == categoryId)
            .firstOrNull
            ?.apiCode ??
        categoryId?.toUpperCase();
    final result = products.where((p) {
      if (matchCategory &&
          categoryId != null &&
          p.categoryId != categoryId &&
          p.category?.code != categoryCode) {
        return false;
      }
      if (matchCategory &&
          subcategoryId != null &&
          p.subcategoryId?.toUpperCase() != subcategoryId!.toUpperCase() &&
          p.subcategory?.code != subcategoryId!.toUpperCase()) {
        return false;
      }
      if (cityId != null &&
          p.cityId != cityId &&
          (p.city ?? '').toLowerCase() != (cityName ?? cityId!).toLowerCase()) {
        return false;
      }
      return (minPrice == null || p.price >= minPrice!) &&
          (maxPrice == null || p.price <= maxPrice!) &&
          (sellerType == null || p.sellerType == sellerType) &&
          (condition == null || p.condition == condition) &&
          (contains(p.brand, brand) || contains(p.title, brand)) &&
          contains(p.model, model) &&
          contains(p.color, color) &&
          contains(p.storage, storage);
    }).toList();
    if (sort != SortOption.recommended) {
      result.sort(
        (a, b) => switch (sort) {
          SortOption.lowestPrice => a.price.compareTo(b.price),
          SortOption.highestPrice => b.price.compareTo(a.price),
          SortOption.newest =>
            (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(
              a.createdAt?.millisecondsSinceEpoch ?? 0,
            ),
          SortOption.recommended => 0,
        },
      );
    }
    return result;
  }

  Map<String, dynamic> toJson() => {
    ...productParameters,
    'categoryId': categoryId,
    'subcategoryId': subcategoryId,
    'cityId': cityId,
    'minPrice': minPrice,
    'maxPrice': maxPrice,
    'sort': sort.name,
    if (sellerType != null) 'sellerType': sellerType!.code,
  };
}

int countActiveListingFilters({
  ListingFilter? filter,
  String? selectedSubcategoryId,
  String selectedBrand = 'all',
  String searchQuery = '',
}) {
  var count = [
    filter?.brand,
    filter?.model,
    filter?.color,
    filter?.storage,
    filter?.condition,
  ].whereType<Object>().length;
  if ((selectedSubcategoryId ?? filter?.subcategoryId)?.isNotEmpty == true) {
    count++;
  }
  if (filter?.cityId?.isNotEmpty == true) count++;
  if (filter?.minPrice != null) count++;
  if (filter?.maxPrice != null) count++;
  if (filter?.sellerType != null) count++;
  if (filter?.sort != null && filter!.sort != SortOption.recommended) count++;
  if (selectedBrand != 'all') count++;
  if (searchQuery.trim().isNotEmpty) count++;
  return count;
}
