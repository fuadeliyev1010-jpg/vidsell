import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/home/utils/seller_listings.dart';
import 'package:vidsell/features/messages/model/conversation_model.dart';
import 'package:vidsell/features/messages/pages/chat_detail_page.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/core/utils/currency_formatter.dart';
import 'package:vidsell/models/product/product.dart';
import 'package:vidsell/models/enums/seller_type.dart';

Future<void> openChat(
  BuildContext context, {
  required String otherUserId,
  String? productId,
  String? conversationId,
  ConversationModel? conversation,
  Product? product,
  String? otherUserName,
  String? otherUserAvatar,
  String? initialMessage,
  bool sellerIsStore = false,
}) async {
  final id = otherUserId.trim();
  if (id.isEmpty) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.genericError)));
    return;
  }
  final currentUserId = context.read<AuthBloc>().state.session?.user.id;
  if (isOwnSeller(currentUserId, id)) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.cannotMessageYourself)));
    return;
  }

  await context.goTo<void>(
    ChatDetailPage(
      otherUserId: id,
      conversationId: conversationId,
      initialConversation: conversation,
      sellerIsStore: sellerIsStore || product?.sellerType == SellerType.store,
      listingId: productId ?? product?.id,
      listingTitle: product?.title,
      listingImage:
          product?.thumbnailUrl ??
          (product?.imageUrls.isNotEmpty == true
              ? product!.imageUrls.first
              : null),
      listingPrice: product == null
          ? conversation?.listingPrice
          : CurrencyFormatter.formatPrice(product.price, product.currency),
      userName: [
        otherUserName,
        product?.sellerName,
        product?.sellerHandle,
        context.l10n.sellerLabel,
      ].firstWhere((name) => name?.trim().isNotEmpty == true)!.trim(),
      userAvatar: otherUserAvatar ?? product?.sellerAvatarUrl,
      initialMessage: initialMessage,
    ),
  );
}
