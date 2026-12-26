import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/models/store/my_store.dart';
import 'package:vidsell/models/store/public_store_profile.dart';
import 'package:vidsell/models/store/store.dart';
import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/models/store/store_statistics.dart';

abstract interface class BusinessRepository {
  StoreDraft? get currentDraft;

  void saveDraft(StoreDraft draft);
  Future<MyStore> createStoreApplication(StoreDraft draft);
  Future<MyStore> updateMyStore(StoreDraft draft);
  Future<MyStore> deactivateMyStore();
  Future<MyStore> reactivateMyStore();
  Future<void> deleteMyStore();
  Future<MyStore?> fetchMyStore();
  Future<PublicStoreProfile?> fetchPublicStore(String sellerId);
  Future<List<Store>> fetchPublicStores();
  Future<List<Product>> fetchPublicStoreProducts(
    String sellerId, {
    int page = 1,
  });
  Future<PageResponse<Product>> fetchPublicStoreProductPage(
    String sellerId, {
    int page = 1,
    int size = 20,
  });
  Future<StoreStatistics> fetchMyStoreStatistics({String range = '7d'});
}

class StoreApplicationDetailsUpdateException implements Exception {
  const StoreApplicationDetailsUpdateException(this.store, this.cause);

  final MyStore store;
  final ApiException cause;
}
