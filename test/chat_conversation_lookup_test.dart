import 'package:flutter_test/flutter_test.dart';
import 'package:vidsell/features/messages/model/conversation_model.dart';
import 'package:vidsell/features/messages/utils/chat_conversation_lookup.dart';

void main() {
  ConversationModel conversation({
    required String id,
    required String userId,
    String? productId,
    DateTime? updatedAt,
  }) => ConversationModel(
    id: id,
    participantId: userId,
    participantName: userId,
    listingId: productId,
    lastMessage: '',
    updatedAt: updatedAt,
    unreadCount: 0,
  );

  test('matches the same user and exact product', () {
    final match = findChatConversation(
      conversations: [
        conversation(id: 'another-user', userId: 'seller-2', productId: 'p1'),
        conversation(
          id: 'another-product',
          userId: 'seller-1',
          productId: 'p2',
        ),
        conversation(id: 'exact', userId: 'seller-1', productId: 'p1'),
      ],
      otherUserId: 'seller-1',
      productId: 'p1',
    );

    expect(match.rule, 'same-user-and-product');
    expect(match.conversation?.id, 'exact');
  });

  test('null product only matches null-product conversation first', () {
    final match = findChatConversation(
      conversations: [
        conversation(
          id: 'listing',
          userId: 'seller-1',
          productId: 'p1',
          updatedAt: DateTime(2026, 11, 14),
        ),
        conversation(id: 'store', userId: 'seller-1'),
      ],
      otherUserId: 'seller-1',
      productId: null,
    );

    expect(match.rule, 'same-user-and-product');
    expect(match.conversation?.id, 'store');
  });

  test('store lookup falls back to most recent conversation for the user', () {
    final match = findChatConversation(
      conversations: [
        conversation(
          id: 'older',
          userId: 'seller-1',
          productId: 'p1',
          updatedAt: DateTime(2026, 11, 13),
        ),
        conversation(
          id: 'newest',
          userId: 'seller-1',
          productId: 'p2',
          updatedAt: DateTime(2026, 11, 14),
        ),
      ],
      otherUserId: 'seller-1',
      productId: null,
    );

    expect(match.rule, 'same-user-most-recent');
    expect(match.conversation?.id, 'newest');
  });

  test('a product-specific miss does not fall back to another listing', () {
    final match = findChatConversation(
      conversations: [
        conversation(id: 'other', userId: 'seller-1', productId: 'p1'),
      ],
      otherUserId: 'seller-1',
      productId: 'p2',
    );

    expect(match.rule, 'no-match');
    expect(match.conversation, isNull);
  });
}
