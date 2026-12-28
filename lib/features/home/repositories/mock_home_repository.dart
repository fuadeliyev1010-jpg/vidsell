import 'package:vidsell/features/discover/models/listing_filter.dart';
import 'package:vidsell/features/home/repositories/home_repository.dart';
import 'package:vidsell/features/cabinet/repositories/user_listing_repository.dart';
import 'package:vidsell/models/common/page_response.dart';
import 'package:vidsell/models/enums/feed_content_type.dart';
import 'package:vidsell/models/enums/feed_tab.dart';
import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/video/feed_item.dart';

class MockHomeRepository implements HomeRepository {
  MockHomeRepository({this.userListingRepository});

  final UserListingRepository? userListingRepository;

  static const _videoUrl = 'assets/images/mock_listing.mp4';
  static const _thumbnailUrl = 'assets/images/mock_listing_thumb.jpg';

  static final _listings = <FeedItem>[
    _feedItem(
      id: 'listing-1',
      title: 'Smartfon Apple iPhone 17 Pro 256GB Cosmic Orange MG7L4LL/A',
      price: 2890.24,
      currency: 'AZN',
      sellerName: 'TechStore',
      sellerHandle: '@TechStore',
      sellerId: 'techstore-1',
      city: 'İstanbul',
      cityId: 'istanbul',
      categoryId: 'electronics',
      categoryLabel: 'Elektronik',
      subcategoryId: 'phones',
      subcategoryLabel: 'Telefonlar',
      latitude: 41.0082,
      longitude: 28.9784,
      shareUrl: 'https://vidsell.az/listing/1',
    ),
    _feedItem(
      id: 'listing-2',
      title: 'Samsung Galaxy S24 Ultra 512GB',
      price: 1749,
      currency: 'AZN',
      sellerName: 'Mobile House',
      sellerHandle: '@MobileHouse',
      sellerId: 'mobilehouse-2',
      city: 'İstanbul',
      cityId: 'istanbul',
      categoryId: 'electronics',
      categoryLabel: 'Elektronik',
      subcategoryId: 'phones',
      subcategoryLabel: 'Telefonlar',
      latitude: 41.0240,
      longitude: 29.0374,
      shareUrl: 'https://vidsell.az/listing/2',
    ),
    _feedItem(
      id: 'listing-3',
      title: 'Sony WH-1000XM5 simsiz qulaqlıq',
      price: 420,
      currency: 'AZN',
      sellerName: 'Audio Lab',
      sellerHandle: '@AudioLab',
      sellerId: 'audiolab-3',
      city: 'İstanbul',
      cityId: 'istanbul',
      categoryId: 'electronics',
      categoryLabel: 'Elektronik',
      subcategoryId: 'audio',
      subcategoryLabel: 'Səs avadanlığı',
      latitude: 41.0166,
      longitude: 28.9630,
      shareUrl: 'https://vidsell.az/listing/3',
    ),
    _feedItem(
      id: 'listing-4',
      title: 'Apple MacBook Air M2',
      price: 899,
      currency: 'AZN',
      sellerName: 'TechStore',
      sellerHandle: '@TechStore',
      sellerId: 'techstore-1',
      city: 'İstanbul',
      cityId: 'istanbul',
      categoryId: 'electronics',
      categoryLabel: 'Elektronik',
      subcategoryId: 'computers',
      subcategoryLabel: 'Noutbuklar',
      latitude: 40.9870,
      longitude: 29.0420,
      shareUrl: 'https://vidsell.az/listing/4',
    ),
    _feedItem(
      id: 'listing-5',
      title: 'PlayStation 5 Slim',
      price: 1250,
      currency: 'AZN',
      sellerName: 'Game Zone',
      sellerHandle: '@GameZone',
      sellerId: 'gamezone-5',
      city: 'İstanbul',
      cityId: 'istanbul',
      categoryId: 'electronics',
      categoryLabel: 'Elektronik',
      subcategoryId: 'gaming',
      subcategoryLabel: 'Oyun konsolları',
      latitude: 41.0450,
      longitude: 29.0040,
      shareUrl: 'https://vidsell.az/listing/5',
    ),
    _feedItem(
      id: 'listing-6',
      title: 'Google Pixel 9 Pro',
      price: 649,
      currency: 'AZN',
      sellerName: 'Future Store',
      sellerHandle: '@FutureStore',
      sellerId: 'futurestore-6',
      city: 'İstanbul',
      cityId: 'istanbul',
      categoryId: 'electronics',
      categoryLabel: 'Elektronik',
      subcategoryId: 'phones',
      subcategoryLabel: 'Telefonlar',
      latitude: 41.0315,
      longitude: 28.9760,
      shareUrl: 'https://vidsell.az/listing/6',
    ),
    _feedItem(
      id: 'listing-7',
      title: '2022 Volkswagen Golf 1.5 TSI',
      price: 1250000,
      currency: 'TRY',
      sellerName: 'Ankara Motors',
      sellerHandle: '@AnkaraMotors',
      sellerId: 'ankara-motors',
      city: 'Ankara',
      cityId: 'ankara',
      categoryId: 'vehicles',
      categoryLabel: 'Nəqliyyat',
      subcategoryId: 'cars',
      subcategoryLabel: 'Avtomobillər',
      latitude: 39.9334,
      longitude: 32.8597,
      shareUrl: 'https://vidsell.az/listing/7',
    ),
    _feedItem(
      id: 'listing-8',
      title: 'Xiaomi 14T Pro 512GB',
      price: 42999,
      currency: 'TRY',
      sellerName: 'Izmir Mobile',
      sellerHandle: '@IzmirMobile',
      sellerId: 'izmir-mobile',
      city: 'İzmir',
      cityId: 'izmir',
      categoryId: 'electronics',
      categoryLabel: 'Elektronik',
      subcategoryId: 'phones',
      subcategoryLabel: 'Telefonlar',
      latitude: 38.4237,
      longitude: 27.1428,
      shareUrl: 'https://vidsell.az/listing/8',
    ),
    _feedItem(
      id: 'listing-9',
      title: 'Antalya mərkəzdə 2+1 mənzil',
      price: 4850000,
      currency: 'TRY',
      sellerName: 'Antalya Homes',
      sellerHandle: '@AntalyaHomes',
      sellerId: 'antalya-homes',
      city: 'Antalya',
      cityId: 'antalya',
      categoryId: 'real-estate',
      categoryLabel: 'Daşınmaz əmlak',
      subcategoryId: 'apartments',
      subcategoryLabel: 'Mənzillər',
      latitude: 36.8969,
      longitude: 30.7133,
      shareUrl: 'https://vidsell.az/listing/9',
    ),
    _feedItem(
      id: 'listing-10',
      title: 'Yeni nəsil espresso qəhvə aparatı',
      price: 18500,
      currency: 'TRY',
      sellerName: 'Bursa Living',
      sellerHandle: '@BursaLiving',
      sellerId: 'bursa-living',
      city: 'Bursa',
      cityId: 'bursa',
      categoryId: 'home-appliances',
      categoryLabel: 'Məişət texnikası',
      subcategoryId: 'kitchen',
      subcategoryLabel: 'Mətbəx texnikası',
      latitude: 40.1885,
      longitude: 29.0610,
      shareUrl: 'https://vidsell.az/listing/10',
    ),
    _feedItem(
      id: 'listing-11',
      title: 'Əl işi xüsusi gün donu',
      price: 7250,
      currency: 'TRY',
      sellerName: 'Konya Style',
      sellerHandle: '@KonyaStyle',
      sellerId: 'konya-style',
      city: 'Konya',
      cityId: 'konya',
      categoryId: 'special-occasion-clothing',
      categoryLabel: 'Geyim',
      subcategoryId: 'dresses',
      subcategoryLabel: 'Xüsusi gün geyimləri',
      latitude: 37.8746,
      longitude: 32.4932,
      shareUrl: 'https://vidsell.az/listing/11',
    ),
    _feedItem(
      id: 'listing-12',
      title: 'Lenovo ThinkPad E14 Gen 5',
      price: 36900,
      currency: 'TRY',
      sellerName: 'Trabzon Tech',
      sellerHandle: '@TrabzonTech',
      sellerId: 'trabzon-tech',
      city: 'Trabzon',
      cityId: 'trabzon',
      categoryId: 'electronics',
      categoryLabel: 'Elektronik',
      subcategoryId: 'computers',
      subcategoryLabel: 'Noutbuklar',
      latitude: 41.0027,
      longitude: 39.7168,
      shareUrl: 'https://vidsell.az/listing/12',
    ),
    _feedItem(
      id: 'listing-13',
      title: '2023 Honda PCX 125',
      price: 185000,
      currency: 'TRY',
      sellerName: 'Adana Auto',
      sellerHandle: '@AdanaAuto',
      sellerId: 'adana-auto',
      city: 'Adana',
      cityId: 'adana',
      categoryId: 'vehicles',
      categoryLabel: 'Nəqliyyat',
      subcategoryId: 'motorcycles',
      subcategoryLabel: 'Motosikletlər',
      latitude: 36.9914,
      longitude: 35.3308,
      shareUrl: 'https://vidsell.az/listing/13',
    ),
    _feedItem(
      id: 'listing-14',
      title: 'Dəriyə qulluq üçün premium dəst',
      price: 2450,
      currency: 'TRY',
      sellerName: 'Samsun Beauty',
      sellerHandle: '@SamsunBeauty',
      sellerId: 'samsun-beauty',
      city: 'Samsun',
      cityId: 'samsun',
      categoryId: 'cosmetics',
      categoryLabel: 'Kosmetika',
      subcategoryId: 'skin-care',
      subcategoryLabel: 'Dəriyə qulluq',
      latitude: 41.2867,
      longitude: 36.3300,
      shareUrl: 'https://vidsell.az/listing/14',
    ),
    _feedItem(
      id: 'listing-15',
      title: 'Ağıllı robot tozsoran',
      price: 12999,
      currency: 'TRY',
      sellerName: 'Gaziantep Home',
      sellerHandle: '@GaziantepHome',
      sellerId: 'gaziantep-home',
      city: 'Gaziantep',
      cityId: 'gaziantep',
      categoryId: 'home-appliances',
      categoryLabel: 'Məişət texnikası',
      subcategoryId: 'cleaning',
      subcategoryLabel: 'Təmizlik texnikası',
      latitude: 37.0662,
      longitude: 37.3833,
      shareUrl: 'https://vidsell.az/listing/15',
    ),
    _feedItem(
      id: 'listing-16',
      title: '2019 Renault Clio 1.0 TCe',
      price: 890000,
      currency: 'TRY',
      sellerName: 'Eskisehir Motors',
      sellerHandle: '@EskisehirMotors',
      sellerId: 'eskisehir-motors',
      city: 'Eskişehir',
      cityId: 'eskisehir',
      categoryId: 'vehicles',
      categoryLabel: 'Nəqliyyat',
      subcategoryId: 'cars',
      subcategoryLabel: 'Avtomobillər',
      latitude: 39.7667,
      longitude: 30.5256,
      shareUrl: 'https://vidsell.az/listing/16',
    ),
  ];

  static FeedItem _feedItem({
    required String id,
    required String title,
    required double price,
    required String currency,
    required String sellerName,
    required String sellerHandle,
    required String sellerId,
    required String city,
    required String cityId,
    required String categoryId,
    required String categoryLabel,
    required String subcategoryId,
    required String subcategoryLabel,
    required double latitude,
    required double longitude,
    required String shareUrl,
  }) {
    final product = Product(
      id: id,
      title: title,
      price: price,
      status: ProductStatus.active,
      currency: currency,
      imageUrls: const [_thumbnailUrl],
      categoryId: categoryId,
      categoryLabel: categoryLabel,
      subcategoryId: subcategoryId,
      subcategoryLabel: subcategoryLabel,
      city: city,
      cityId: cityId,
      sellerId: sellerId,
      sellerName: sellerName,
      sellerHandle: sellerHandle,
      shareUrl: shareUrl,
      latitude: latitude,
      longitude: longitude,
      createdAt: DateTime.utc(2026, 1, 1),
    );
    return FeedItem(
      videoId: 'video-$id',
      thumbnailUrl: _thumbnailUrl,
      hlsUrl: _videoUrl,
      rawUrl: _videoUrl,
      durationSeconds: 30,
      contentType: FeedContentType.recent,
      products: [product],
      createdAt: product.createdAt,
      ownerId: sellerId,
      ownerName: sellerName,
      ownerAvatarUrl: product.sellerAvatarUrl,
    );
  }

  @override
  Future<PageResponse<FeedItem>> fetchListings({
    int page = 1,
    int size = 5,
    String? categoryId,
    String? subcategoryId,
    String? brand,
    String? cityId,
    String? sellerId,
    FeedTab tab = FeedTab.forYou,
    double? latitude,
    double? longitude,
    SellerType? sellerType,
    ListingFilter? filter,
    bool productsOnly = false,
  }) async {
    final start = (page - 1) * size;
    final userListings =
        await userListingRepository?.fetchMyListings(
          status: ProductStatus.active,
        ) ??
        const [];
    final allListings = [
      ...userListings.map(_feedItemFromProduct),
      ..._listings,
    ];
    final listings = allListings
        .where((item) {
          final product = item.product;
          if (product == null) {
            return categoryId == null &&
                subcategoryId == null &&
                brand == null &&
                cityId == null &&
                sellerId == null;
          }
          if (categoryId != null && product.categoryId != categoryId) {
            return false;
          }
          if (subcategoryId != null && product.subcategoryId != subcategoryId) {
            return false;
          }
          if (brand != null &&
              !product.brand.toLowerCase().contains(brand.toLowerCase()) &&
              !product.title.toLowerCase().contains(brand.toLowerCase())) {
            return false;
          }
          if (cityId != null && product.cityId != cityId) return false;
          if (sellerId != null && product.sellerId != sellerId) return false;
          return true;
        })
        .toList(growable: false);
    final end = (start + size).clamp(0, listings.length);
    final items = listings.sublist(start, end);
    return PageResponse(
      items: items,
      page: page - 1,
      size: items.length,
      totalElements: listings.length,
      totalPages: (listings.length / size).ceil(),
      last: end >= listings.length,
    );
  }

  static FeedItem _feedItemFromProduct(Product product) => FeedItem(
    videoId: 'video-${product.id}',
    thumbnailUrl: product.imageUrls.isEmpty ? null : product.imageUrls.first,
    hlsUrl: _videoUrl,
    rawUrl: _videoUrl,
    durationSeconds: 30,
    contentType: FeedContentType.recent,
    products: [product],
    createdAt: product.createdAt,
    ownerId: product.sellerId,
    ownerName: product.sellerName,
    ownerAvatarUrl: product.sellerAvatarUrl,
  );
}
