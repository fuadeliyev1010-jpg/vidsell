import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:vidsell/core/utils/call_seller.dart';
import 'package:vidsell/core/widgets/store_phone_picker.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/discover/repositories/engagement_repository.dart';
import 'package:vidsell/features/home/repositories/listing_detail_repository.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/enums/seller_type.dart';
import 'package:vidsell/models/store/public_store_profile.dart';
import 'package:vidsell/models/store/store_phone_number.dart';

class ResolvedSellerPhones {
  const ResolvedSellerPhones({required this.phones, this.isStore = false});

  final List<StorePhoneNumber> phones;
  final bool isStore;
}

Future<ResolvedSellerPhones> resolveSellerPhones(
  BuildContext context, {
  StorePhoneNumber? directPhone,
  String? productId,
  String? otherUserId,
  bool sellerIsStore = false,
}) async {
  BusinessRepository? businessRepository;
  Object? productLookupError;
  if (otherUserId?.isNotEmpty == true) {
    try {
      businessRepository = context.read<BusinessRepository>();
    } on ProviderNotFoundException {
      productLookupError = null;
    } catch (error) {
      productLookupError = error;
    }
  }

  if (directPhone?.hasNumber == true) {
    var isStore = sellerIsStore;
    if (!isStore && businessRepository != null) {
      isStore = await _isStore(businessRepository, otherUserId: otherUserId);
    }
    return ResolvedSellerPhones(phones: [directPhone!], isStore: isStore);
  }

  if (productId?.isNotEmpty == true) {
    try {
      final listingRepository = context.read<ListingDetailRepository>();
      final product = await listingRepository.fetchListing(productId!);
      if (product.sellerPhone?.hasNumber == true) {
        return ResolvedSellerPhones(
          phones: [product.sellerPhone!],
          isStore: sellerIsStore || product.sellerType == SellerType.store,
        );
      }
      sellerIsStore = sellerIsStore || product.sellerType == SellerType.store;
    } on ProviderNotFoundException {
      productLookupError = null;
    } catch (error) {
      productLookupError = error;
    }
  }

  PublicStoreProfile? store;
  if (otherUserId?.isNotEmpty == true && businessRepository != null) {
    try {
      store = await businessRepository.fetchPublicStore(otherUserId!);
    } on ProviderNotFoundException {
      productLookupError = null;
    } catch (error) {
      productLookupError ??= error;
    }
  }
  final storePhones =
      store?.phoneNumbers
          .where((phone) => phone.hasNumber)
          .toList(growable: false) ??
      const <StorePhoneNumber>[];
  if (storePhones.isNotEmpty) {
    return ResolvedSellerPhones(phones: storePhones, isStore: true);
  }
  if (sellerIsStore || store?.storeStatus == 'ACTIVE') {
    return const ResolvedSellerPhones(phones: [], isStore: true);
  }
  if (productLookupError != null) throw productLookupError;
  return const ResolvedSellerPhones(phones: []);
}

Future<void> resolveAndCallSeller(
  BuildContext context, {
  StorePhoneNumber? directPhone,
  String? productId,
  String? otherUserId,
  bool sellerIsStore = false,
}) async {
  try {
    final resolution = await resolveSellerPhones(
      context,
      directPhone: directPhone,
      productId: productId,
      otherUserId: otherUserId,
      sellerIsStore: sellerIsStore,
    );
    if (!context.mounted) return;
    await callResolvedSeller(context, resolution, sellerId: otherUserId);
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.localizedApiError(error))),
    );
  }
}

Future<void> callResolvedSeller(
  BuildContext context,
  ResolvedSellerPhones resolution, {
  String? sellerId,
}) async {
  final phones = resolution.phones;
  if (phones.isEmpty) return;
  final engagementRepository =
      resolution.isStore && sellerId?.isNotEmpty == true
      ? context.read<EngagementRepository>()
      : null;
  final phone = phones.length == 1
      ? phones.single
      : await showStorePhonePicker(context, phones);
  if (phone == null || !context.mounted) return;
  final launched = await callSeller(context, phone);
  if (!launched || engagementRepository == null) return;
  try {
    await engagementRepository.recordStoreCall(sellerId!);
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.localizedApiError(error))),
    );
  }
}

Future<bool> _isStore(
  BusinessRepository businessRepository, {
  required String? otherUserId,
}) async {
  if (otherUserId?.isNotEmpty != true) return false;
  try {
    final profile = await businessRepository.fetchPublicStore(otherUserId!);
    return profile?.storeStatus == 'ACTIVE';
  } catch (_) {
    return false;
  }
}
