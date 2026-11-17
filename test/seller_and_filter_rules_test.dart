import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/utils/currency_formatter.dart';
import 'package:vidsell/features/discover/models/listing_filter.dart';
import 'package:vidsell/features/discover/pages/filter_page.dart';
import 'package:vidsell/features/home/utils/seller_listings.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/common/api_error.dart';
import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/product/product.dart';

void main() {
  test('seller-owned listings suppress buyer actions', () {
    expect(isOwnSeller('seller-1', 'seller-1'), isTrue);
    expect(isOwnSeller('seller-1', 'seller-2'), isFalse);
    expect(isOwnSeller(null, 'seller-1'), isFalse);
  });

  test('seller listing results keep only unique active listings by seller', () {
    final products = [
      _product('open', 'seller-1'),
      _product('active', 'seller-1'),
      _product('active', 'seller-1'),
      _product('inactive', 'seller-1', status: ProductStatus.inactive),
      _product('other-seller', 'seller-2'),
    ];

    expect(
      activeSellerListings(
        products,
        sellerId: 'seller-1',
        excludedProductId: 'open',
      ).map((product) => product.id),
      ['active'],
    );
  });

  test('TRY uses the Turkish lira symbol', () {
    expect(CurrencyFormatter.formatPrice(2980, 'TRY'), '2980 ₺');
  });

  test('seller type options are distinct and localized', () async {
    expect(sellerTypeFilterOptions, [SellerType.individual, SellerType.store]);

    final tr = await AppLocalizations.delegate.load(const Locale('tr'));
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    const apiLabels = {
      'INDIVIDUAL': {'labelTr': 'Bireysel', 'labelEn': 'Individual'},
      'STORE': {'labelTr': 'Mağaza', 'labelEn': 'Store'},
    };

    expect(
      sellerTypeFilterLabel(SellerType.individual, tr, apiLabels: apiLabels),
      'Bireysel',
    );
    expect(
      sellerTypeFilterLabel(
        SellerType.store,
        en,
        apiLabels: apiLabels,
        languageCode: 'en',
      ),
      'Store',
    );
    expect(sellerTypeFilterLabel(SellerType.individual, tr), 'Bireysel');
  });

  test('category alone is not counted as an active user filter', () {
    expect(
      countActiveListingFilters(
        filter: const ListingFilter(categoryId: 'ELECTRONICS'),
      ),
      0,
    );
    expect(
      countActiveListingFilters(
        filter: const ListingFilter(categoryId: 'ELECTRONICS', minPrice: 100),
      ),
      1,
    );
  });

  test('API error mapper never exposes a raw code or message key', () async {
    final tr = await AppLocalizations.delegate.load(const Locale('tr'));
    final message = tr.localizedApiError(
      const ApiException(
        'error.validation.failed',
        apiError: ApiError(
          code: 'VALIDATION_FAILED',
          messageKey: 'error.validation.failed',
        ),
      ),
    );

    expect(message, 'Bir sorun oluştu.');
    expect(message, isNot(contains('VALIDATION_FAILED')));
    expect(message, isNot(contains('error.validation.failed')));
  });

  test('listing transition errors use a localized message', () async {
    final tr = await AppLocalizations.delegate.load(const Locale('tr'));
    for (final code in [
      'ERROR_PRODUCT_STATUS_TRANSITION_NOT_ALLOWED',
      'STATUS_CHANGE_NOT_ALLOWED',
    ]) {
      final message = tr.localizedApiError(
        ApiException('not allowed', apiError: ApiError(code: code)),
      );
      expect(message, tr.listingStatusTransitionNotAllowed);
      expect(message, isNot(contains(code)));
    }
  });
}

Product _product(
  String id,
  String sellerId, {
  ProductStatus status = ProductStatus.active,
}) => Product(id: id, title: id, price: 10, sellerId: sellerId, status: status);
