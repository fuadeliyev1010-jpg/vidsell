import '../enums/product_category.dart';

class FavoriteSummary {
  const FavoriteSummary({
    required this.listings,
    required this.searches,
    required this.stores,
    this.categories = const [],
  });

  final int listings;
  final int searches;
  final int stores;
  final List<FavoriteCategoryCount> categories;

  factory FavoriteSummary.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    final categories = data['categories'];
    return FavoriteSummary(
      listings: _int(data['listings']),
      searches: _int(data['searches']),
      stores: _int(data['stores']),
      categories: categories is List
          ? categories
                .whereType<Map>()
                .map(
                  (item) => FavoriteCategoryCount.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const [],
    );
  }

  static int _int(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
}

class FavoriteCategoryCount {
  const FavoriteCategoryCount({required this.category, required this.count});

  final ProductCategory? category;
  final int count;

  factory FavoriteCategoryCount.fromJson(Map<String, dynamic> json) =>
      FavoriteCategoryCount(
        category: ProductCategory.fromCode(json['category']?.toString()),
        count: json['count'] is num
            ? (json['count'] as num).toInt()
            : int.tryParse('${json['count']}') ?? 0,
      );
}
