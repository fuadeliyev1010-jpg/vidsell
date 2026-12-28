import 'package:flutter/foundation.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/features/discover/models/subcategory.dart';
import 'package:vidsell/features/discover/repositories/subcategory_repository.dart';

class ApiSubcategoryRepository implements SubcategoryRepository {
  ApiSubcategoryRepository(this._client);

  final ApiClient _client;

  @override
  Future<List<String>> fetchCategories() async {
    final data = await _client.get('/products/categories');
    if (data is! List) {
      throw StateError('Invalid product categories response.');
    }
    return List.unmodifiable(
      data.map((category) {
        if (category is! String || category.trim().isEmpty) {
          throw StateError('Invalid product category value.');
        }
        return category.trim();
      }),
    );
  }

  @override
  Future<List<Subcategory>> fetchForCategory(String categoryId) async {
    final category = Subcategory.categoryCodeFor(categoryId);
    try {
      final data = await _client.get(
        '/products/subcategory-options',
        queryParameters: {'category': category},
      );
      if (data is! List) {
        throw const FormatException('Invalid category options');
      }
      final seen = <String>{};
      final options = <Subcategory>[];
      for (final item in data.whereType<Map>()) {
        final code = item['code'], label = item['label'];
        if (item['categoryCode'] != category ||
            code is! String ||
            code.trim().isEmpty ||
            !seen.add(code)) {
          continue;
        }
        options.add(
          Subcategory(
            id: code,
            label: label is String && label.trim().isNotEmpty ? label : code,
            categoryId: categoryId,
          ),
        );
      }
      return options;
    } on ApiException catch (e) {
      if (e.statusCode != 404 && e.statusCode != 405) rethrow;
    }
    // Compatibility with older deployments without category-specific options.
    dynamic subcategoryData;
    dynamic enumData;
    var loadingSubcategories = true;
    try {
      subcategoryData = await _client.get('/products/subcategories');
      loadingSubcategories = false;
      enumData = await _client.getEnumCatalog();
      return Subcategory.fromApiResponse(
        subcategoryData,
        enumData,
        categoryId: categoryId,
      );
    } catch (error, stackTrace) {
      if (kDebugMode) {
        final rawSubcategories =
            subcategoryData ??
            (loadingSubcategories && error is ApiException
                ? error.rawResponseBody
                : null);
        final rawEnums =
            enumData ??
            (!loadingSubcategories && error is ApiException
                ? error.rawResponseBody
                : null);
        debugPrint(
          '[Subcategory] Load failed: $error\n'
          '$stackTrace\n'
          'GET /products/subcategories body: $rawSubcategories\n'
          'GET /i18n/enums body: $rawEnums',
        );
      }
      rethrow;
    }
  }
}
