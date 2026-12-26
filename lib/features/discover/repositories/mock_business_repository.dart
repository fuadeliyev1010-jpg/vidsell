import 'package:vidsell/features/discover/models/store_draft.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/store/my_store.dart';
import 'package:vidsell/models/store/store_statistics.dart';
import 'package:vidsell/models/store/store_stats.dart';
import 'package:vidsell/models/store/public_store_profile.dart';
import 'package:vidsell/models/store/store.dart';

class MockBusinessRepository implements BusinessRepository {
  MockBusinessRepository._();

  static final instance = MockBusinessRepository._();

  StoreDraft? _currentDraft;
  MyStore? _myStore;

  @override
  StoreDraft? get currentDraft => _currentDraft;

  @override
  void saveDraft(StoreDraft draft) {
    _currentDraft = draft;
  }

  @override
  Future<MyStore> createStoreApplication(StoreDraft draft) async {
    if (draft.storeName.trim().isEmpty ||
        draft.description.trim().isEmpty ||
        draft.categoryNames.isEmpty) {
      throw ArgumentError('Bütün vacib sahələri doldurun');
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _currentDraft = draft;
    _myStore = MyStore(
      id: 'store-${DateTime.now().millisecondsSinceEpoch}',
      name: draft.storeName.trim(),
      category: draft.categoryNames.first,
      description: draft.description,
      legalTitle: draft.legalTitle.trim().isEmpty
          ? null
          : draft.legalTitle.trim(),
      phone: draft.mainPhone,
      contactEmail: draft.email,
      workingHours: '${draft.openingTime}-${draft.closingTime}',
      status: 'APPLICATION',
      isOpen: false,
      logoUrl: draft.logoPath,
      stats: const StoreStats(products: 0, views: 0, followers: 0),
    );
    return _myStore!;
  }

  @override
  Future<MyStore> updateMyStore(StoreDraft draft) async {
    final existing = _myStore;
    if (existing == null) throw StateError('Mağaza tapılmadı.');
    _currentDraft = draft;
    _myStore = MyStore(
      id: existing.id,
      name: draft.storeName.trim(),
      category: draft.categoryNames.firstOrNull ?? existing.category,
      description: draft.description,
      legalTitle: draft.legalTitle.trim().isEmpty
          ? null
          : draft.legalTitle.trim(),
      phone: draft.mainPhone.trim().isEmpty
          ? draft.phoneNumber
          : draft.mainPhone,
      contactEmail: draft.email,
      workingHours: '${draft.openingTime}-${draft.closingTime}',
      status: existing.status,
      isOpen: existing.isOpen,
      logoUrl: draft.logoPath,
      rejectionReason: existing.rejectionReason,
      reviewedAt: existing.reviewedAt,
      createdAt: existing.createdAt,
      stats: existing.stats,
      openUntil: existing.openUntil,
    );
    return _myStore!;
  }

  @override
  Future<MyStore> deactivateMyStore() => _setStatus('INACTIVE');

  @override
  Future<MyStore> reactivateMyStore() => _setStatus('ACTIVE');

  Future<MyStore> _setStatus(String status) async {
    final store = _myStore;
    if (store == null) throw StateError('Mağaza tapılmadı.');
    _myStore = MyStore(
      id: store.id,
      name: store.name,
      category: store.category,
      description: store.description,
      legalTitle: store.legalTitle,
      contactEmail: store.contactEmail,
      phone: store.phone,
      workingHours: store.workingHours,
      status: status,
      isOpen: store.isOpen,
      logoUrl: store.logoUrl,
      rejectionReason: store.rejectionReason,
      reviewedAt: store.reviewedAt,
      createdAt: store.createdAt,
      stats: store.stats,
      openUntil: store.openUntil,
    );
    return _myStore!;
  }

  @override
  Future<void> deleteMyStore() async {
    _myStore = null;
    _currentDraft = null;
  }

  @override
  Future<MyStore?> fetchMyStore() async => _myStore;

  @override
  Future<PublicStoreProfile?> fetchPublicStore(String sellerId) async {
    final store = _myStore;
    if (store == null) throw StateError('Mağaza tapılmadı.');
    return PublicStoreProfile(
      sellerId: sellerId,
      storeName: store.name,
      storeStatus: store.status,
      category: store.category,
      legalTitle: store.legalTitle,
      description: store.description,
      logoUrl: store.logoUrl,
      open24Hours: store.openUntil == null,
      opensAt: store.workingHours.split('-').firstOrNull,
      closesAt: store.workingHours.split('-').lastOrNull,
      products: store.stats?.products,
      views: store.stats?.views,
      followers: store.stats?.followers,
    );
  }

  @override
  Future<List<Store>> fetchPublicStores() async => [
    const Store(
      id: 'mock-home-store',
      name: 'Evım Market',
      description: 'mockStoreDescriptionHome',
    ),
    const Store(
      id: 'mock-tech-store',
      name: 'Texno Dünya',
      description: 'mockStoreDescriptionTech',
    ),
    const Store(
      id: 'mock-fashion-store',
      name: 'Moda Geyim',
      description: 'mockStoreDescriptionFashion',
    ),
    const Store(
      id: 'mock-auto-store',
      name: 'Auto Plus',
      description: 'mockStoreDescriptionAuto',
    ),
    const Store(
      id: 'mock-garden-store',
      name: 'Bağçam',
      description: 'mockStoreDescriptionGarden',
    ),
    const Store(
      id: 'mock-tools-store',
      name: 'Usta Alət',
      description: 'mockStoreDescriptionTools',
    ),
    const Store(
      id: 'mock-baby-store',
      name: 'Körpə Aləmi',
      description: 'mockStoreDescriptionBaby',
    ),
    const Store(
      id: 'mock-books-store',
      name: 'Kitab Evi',
      description: 'mockStoreDescriptionBooks',
    ),
  ];

  @override
  Future<List<Product>> fetchPublicStoreProducts(
    String sellerId, {
    int page = 1,
  }) async => const [];

  @override
  Future<PageResponse<Product>> fetchPublicStoreProductPage(
    String sellerId, {
    int page = 1,
    int size = 20,
  }) async => PageResponse<Product>(
    items: const [],
    page: page - 1,
    size: size,
    totalElements: 0,
    totalPages: 0,
    last: true,
  );

  @override
  Future<StoreStatistics> fetchMyStoreStatistics({String range = '7d'}) async {
    final pointCount = range == '30d' ? 30 : 7;
    final startDate = DateTime.now().subtract(Duration(days: pointCount - 1));
    final series = List<DailyPoint>.generate(pointCount, (index) {
      final day = index + 1;
      return DailyPoint(
        date: startDate.add(Duration(days: index)),
        views: 80 + (day * 17 % 120),
        calls: 2 + (day * 3 % 9),
        messages: 1 + (day * 5 % 7),
      );
    });
    return StoreStatistics(
      views: 1240,
      calls: 38,
      messages: 24,
      listings: 31,
      followers: 14,
      range: range,
      series: series,
    );
  }
}
