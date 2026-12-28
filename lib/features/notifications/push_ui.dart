import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/home/repositories/listing_detail_repository.dart';
import 'package:vidsell/features/home/widgets/product_details_sheet.dart';
import 'package:vidsell/features/messages/pages/chat_detail_page.dart';
import 'package:vidsell/features/messages/repositories/messaging_repository.dart';
import 'package:vidsell/features/notifications/push_service.dart';
import 'package:vidsell/features/notifications/push_transport.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';

class PushPreference extends StatelessWidget {
  const PushPreference({super.key});
  @override
  Widget build(BuildContext context) {
    final push = context.read<PushService?>();
    if (push == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: push,
      builder: (context, _) {
        final l = context.l10n;
        final blocked = push.access == PushAccess.blocked;
        return SwitchListTile(
          title: Text(l.pushTitle),
          subtitle: Text(
            push.failed
                ? l.pushRetry
                : blocked
                ? l.pushBlocked
                : l.pushDescription,
          ),
          value: push.enabled,
          secondary: push.busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.notifications_outlined),
          onChanged: push.busy || push.user == null
              ? null
              : (value) async {
                  if (push.failed) {
                    await push.sync();
                    return;
                  }
                  await push.sync(preference: value);
                  if (value &&
                      push.access == PushAccess.blocked &&
                      context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l.pushBlocked),
                        action: SnackBarAction(
                          label: l.pushOpen,
                          onPressed: openAppSettings,
                        ),
                      ),
                    );
                  }
                },
        );
      },
    );
  }
}

Future<bool> openNotificationTarget(
  BuildContext context,
  PushEvent event,
) async {
  final auth = context.read<AuthBloc?>();
  final owner = auth?.state.session?.user.id;
  if (owner == null || !event.forUser(owner)) return false;
  bool current() => context.mounted && auth?.state.session?.user.id == owner;
  final messages = context.read<MessagingRepository>();
  try {
    if (event.conversationId case final id?) {
      final match = (await messages.fetchConversations())
          .where((c) => c.id == id)
          .firstOrNull;
      if (!context.mounted || !current() || match == null) return false;
      unawaited(
        context.goTo<void>(
          ChatDetailPage(
            conversationId: id,
            initialConversation: match,
            userName: match.participantName,
            userAvatar: match.participantAvatar ?? '',
            otherUserId: match.participantId,
            listingId: match.listingId,
            listingTitle: match.listingTitle,
            listingImage: match.listingImage,
            listingPrice: match.listingPrice,
          ),
        ),
      );
      return true;
    }
    if (event.productId case final id?) {
      final product = await context
          .read<ListingDetailRepository>()
          .fetchListing(id);
      if (!context.mounted || !current() || product.id != id) return false;
      unawaited(showProductDetailsSheet(context, listing: product));
      return true;
    }
  } catch (_) {
    return false;
  }
  return false;
}
