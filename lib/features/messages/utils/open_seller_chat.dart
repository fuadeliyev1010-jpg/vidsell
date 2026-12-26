import 'package:flutter/material.dart';
import 'package:vidsell/features/messages/utils/open_chat.dart';
import 'package:vidsell/models/product/product.dart';

Future<void> openSellerChat(
  BuildContext context,
  Product listing, {
  String? sellerId,
  String? sellerName,
  String? sellerAvatarUrl,
  String? initialMessage,
}) async {
  final resolvedSellerId = sellerId ?? listing.sellerId;
  if (resolvedSellerId == null || resolvedSellerId.isEmpty) return;
  await openChat(
    context,
    otherUserId: resolvedSellerId,
    productId: listing.id,
    product: listing,
    otherUserName: sellerName ?? listing.sellerName ?? listing.sellerHandle,
    otherUserAvatar: sellerAvatarUrl ?? listing.sellerAvatarUrl,
    initialMessage: initialMessage,
  );
}
