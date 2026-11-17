import 'package:vidsell/features/messages/model/conversation_model.dart';

class ChatConversationMatch {
  const ChatConversationMatch({required this.rule, this.conversation});

  final String rule;
  final ConversationModel? conversation;
}

ChatConversationMatch findChatConversation({
  required Iterable<ConversationModel> conversations,
  required String otherUserId,
  required String? productId,
}) {
  final userConversations = conversations
      .where((conversation) => conversation.otherUser.id == otherUserId)
      .toList(growable: false);
  final exactMatch = userConversations
      .where((conversation) => conversation.product?.id == productId)
      .firstOrNull;
  if (exactMatch != null) {
    return ChatConversationMatch(
      rule: 'same-user-and-product',
      conversation: exactMatch,
    );
  }
  if (productId != null || userConversations.isEmpty) {
    return const ChatConversationMatch(rule: 'no-match');
  }

  final mostRecent = userConversations.reduce((latest, candidate) {
    final latestDate =
        latest.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final candidateDate =
        candidate.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return candidateDate.isAfter(latestDate) ? candidate : latest;
  });
  return ChatConversationMatch(
    rule: 'same-user-most-recent',
    conversation: mostRecent,
  );
}
