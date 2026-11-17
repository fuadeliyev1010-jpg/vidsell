import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/messages/model/chat_message_model.dart';
import 'package:vidsell/features/messages/model/conversation_model.dart';
import 'package:vidsell/features/messages/utils/seller_phone_resolver.dart';
import 'package:vidsell/features/messages/repositories/messaging_repository.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_event.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_service.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/messages/utils/chat_conversation_lookup.dart';
import 'package:vidsell/features/discover/repositories/engagement_repository.dart';
import 'package:vidsell/models/enums/report_reason.dart';
import 'package:vidsell/models/social/report_request.dart';
import 'package:vidsell/features/home/utils/seller_listings.dart';

import 'package:vidsell/l10n/app_localizations_extensions.dart';

class ChatDetailPage extends StatefulWidget {
  final String? conversationId;
  final ConversationModel? initialConversation;
  final String userName;
  final String? userAvatar;
  final String? sellerId;
  final String? otherUserId;
  final bool sellerIsStore;
  final String? listingId;
  final String? listingTitle;
  final String? listingImage;
  final String? listingPrice;
  final String? initialMessage;

  const ChatDetailPage({
    super.key,
    this.conversationId,
    this.initialConversation,
    this.userName = 'Vidsell',
    this.userAvatar =
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=200',
    this.sellerId,
    this.otherUserId,
    this.sellerIsStore = false,
    this.listingId,
    this.listingTitle,
    this.listingImage,
    this.listingPrice,
    this.initialMessage,
  });

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  final TextEditingController _messageController = TextEditingController();

  bool _isSelectionMode = false;
  bool _isMuted = false;
  bool _isBlocked = false;
  bool _isLoading = true;
  bool _isSending = false;
  bool _isOwnConversation = false;
  Object? _loadError;
  String? _conversationId;
  String? _sendingMessageId;
  bool _initialMessagePending = false;
  int _localMessageSequence = 0;
  ConversationModel? _conversation;
  final Set<String> _selectedMessageIds = {};
  final Map<String, Object> _failedMessageErrors = {};
  List<ChatMessageModel> _messages = [];
  ResolvedSellerPhones _callResolution = const ResolvedSellerPhones(phones: []);
  bool _isResolvingPhone = false;
  late final ChatRealtimeService _realtimeService;
  StreamSubscription<ChatRealtimeEvent>? _realtimeSubscription;
  StreamSubscription<bool>? _connectionSubscription;
  Timer? _pollTimer;
  bool _isPolling = false;
  bool _pollErrorShown = false;

  void _callOtherUser() {
    callResolvedSeller(
      context,
      _callResolution,
      sellerId: widget.otherUserId ?? widget.sellerId,
    );
  }

  @override
  void initState() {
    super.initState();
    _conversationId = widget.conversationId;
    _conversation = widget.initialConversation;
    _realtimeService = context.read<ChatRealtimeService>();
    _realtimeService.setActiveConversation(_conversationId);
    _realtimeSubscription = _realtimeService.events.listen(_onRealtimeEvent);
    _connectionSubscription = _realtimeService.connectionStates.listen((_) {
      _updatePolling();
    });
    final initialMessage = widget.initialMessage;
    if (initialMessage != null && initialMessage.isNotEmpty) {
      _messageController.text = initialMessage;
      _initialMessagePending = initialMessage.trim().isNotEmpty;
    }
    _updatePolling();
    _loadConversation();
  }

  Future<void> _loadConversation() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final currentUserId = context.read<AuthBloc>().state.session?.user.id;
      final otherUserId = widget.otherUserId ?? widget.sellerId;
      if (isOwnSeller(currentUserId, otherUserId)) {
        if (!mounted) return;
        setState(() {
          _isOwnConversation = true;
          _isLoading = false;
        });
        return;
      }
      final repository = context.read<MessagingRepository>();
      var conversationId = _conversationId;
      ConversationModel? conversation = widget.initialConversation;
      var lookupRule = conversationId == null
          ? 'no-match'
          : 'provided-conversation-id';
      if (conversationId == null &&
          otherUserId != null &&
          otherUserId.isNotEmpty) {
        final conversations = await repository.fetchConversations();
        final match = findChatConversation(
          conversations: conversations,
          otherUserId: otherUserId,
          productId: widget.listingId,
        );
        conversation = match.conversation;
        lookupRule = match.rule;
        conversationId = conversation?.id;
      }
      if (conversation != null &&
          isOwnSeller(currentUserId, conversation.participantId)) {
        if (!mounted) return;
        setState(() {
          _isOwnConversation = true;
          _isLoading = false;
        });
        return;
      }

      final messages = conversationId == null
          ? const <ChatMessageModel>[]
          : await repository.fetchMessages(conversationId);
      debugPrint(
        '[Chat] lookup=$lookupRule conversationId=${conversationId ?? 'none'}',
      );
      debugPrint(
        '[Chat] conversationId=${conversationId ?? 'none'} '
        'messagesLoaded=${messages.length}',
      );
      if (conversationId != null) {
        await repository.markConversationRead(conversationId);
      }
      if (!mounted) return;
      setState(() {
        _conversationId = conversationId;
        _conversation = conversation;
        _isMuted = conversation?.muted ?? false;
        _messages = messages
            .map(
              (message) => message.copyWith(
                isMe:
                    message.isMe ||
                    message.senderId == currentUserId && currentUserId != null,
                isRead:
                    message.isMe ||
                        message.senderId == currentUserId &&
                            currentUserId != null
                    ? message.isRead
                    : true,
              ),
            )
            .toList();
        _isLoading = false;
      });
      _realtimeService.setActiveConversation(conversationId);
      await _resolveCallPhones();
      _updatePolling();
      if (_initialMessagePending) {
        _initialMessagePending = false;
        await _sendMessage();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _resolveCallPhones() async {
    final conversation = _conversation;
    final otherUserId =
        conversation?.otherUser.id ?? widget.otherUserId ?? widget.sellerId;
    if (conversation == null && otherUserId == null) return;
    if (mounted) setState(() => _isResolvingPhone = true);
    try {
      final result = await resolveSellerPhones(
        context,
        directPhone: conversation?.otherUser.phoneDetails,
        productId: conversation?.product?.id ?? widget.listingId,
        otherUserId: otherUserId,
        sellerIsStore: widget.sellerIsStore,
      );
      if (!mounted) return;
      setState(() {
        _callResolution = result;
        _isResolvingPhone = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _callResolution = const ResolvedSellerPhones(phones: []);
        _isResolvingPhone = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  void _toggleMessageSelection(String id) {
    setState(() {
      if (_selectedMessageIds.contains(id)) {
        _selectedMessageIds.remove(id);
        if (_selectedMessageIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedMessageIds.add(id);
        _isSelectionMode = true;
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedMessageIds.clear();
    });
  }

  Future<void> _sendMessage({String? retryMessageId}) async {
    final retryMessage = retryMessageId == null
        ? null
        : _messages
              .where((message) => message.id == retryMessageId)
              .firstOrNull;
    final text = retryMessage?.text ?? _messageController.text.trim();
    if (text.isEmpty ||
        text.runes.length > 2000 ||
        _isSending ||
        _isLoading ||
        _isOwnConversation) {
      return;
    }
    final recipientId = (widget.otherUserId ?? widget.sellerId)?.trim();
    if (_conversationId == null &&
        (recipientId == null ||
            recipientId.isEmpty ||
            isOwnSeller(
              context.read<AuthBloc>().state.session?.user.id,
              recipientId,
            ))) {
      return;
    }
    final localId =
        retryMessageId ??
        'local-${DateTime.now().microsecondsSinceEpoch}-${_localMessageSequence++}';
    if (retryMessage == null) {
      setState(() {
        _messages.add(
          ChatMessageModel(
            id: localId,
            conversationId: _conversationId ?? '',
            text: text,
            createdAt: DateTime.now(),
            isMe: true,
          ),
        );
        _sendingMessageId = localId;
        _isSending = true;
      });
      _messageController.clear();
    } else {
      setState(() {
        _sendingMessageId = localId;
        _isSending = true;
      });
    }

    try {
      final repository = context.read<MessagingRepository>();
      late final ChatMessageModel message;
      var conversation = _conversation;
      if (_conversationId == null) {
        conversation = await repository.createConversation(
          recipientId: recipientId!,
          productId: widget.listingId,
          content: text,
          participantName: widget.userName,
          participantAvatar: widget.userAvatar,
          listingTitle: widget.listingTitle,
          listingImage: widget.listingImage,
          listingPrice: widget.listingPrice,
        );
        message = ChatMessageModel(
          id: localId,
          conversationId: conversation.id,
          text: text,
          createdAt: conversation.updatedAt ?? DateTime.now(),
          isMe: true,
        );
      } else {
        message = await repository.sendMessage(_conversationId!, text);
      }
      if (!mounted) return;
      setState(() {
        _conversation = conversation;
        _conversationId = conversation?.id ?? _conversationId;
        _isMuted = conversation?.muted ?? _isMuted;
        _messages.removeWhere((item) => item.id == localId);
        _messages.add(message);
        _failedMessageErrors.remove(localId);
        _sendingMessageId = null;
        _isSending = false;
      });
      _realtimeService.setActiveConversation(_conversationId);
      _updatePolling();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _failedMessageErrors[localId] = error;
        _sendingMessageId = null;
        _isSending = false;
      });
    }
  }

  void _onRealtimeEvent(ChatRealtimeEvent event) {
    final conversationId = _conversationId;
    if (event is ChatRealtimeMessageCreated &&
        event.conversationId == conversationId) {
      final currentUserId = context.read<AuthBloc>().state.session?.user.id;
      final message = event.message.copyWith(
        isMe: currentUserId != null && event.message.senderId == currentUserId,
        isRead: true,
      );
      if (!mounted || _messages.any((item) => item.id == message.id)) return;
      setState(() {
        _messages.removeWhere(
          (item) =>
              item.id.startsWith('local-') &&
              item.isMe == message.isMe &&
              item.text == message.text,
        );
        _messages.add(message);
      });
      if (!message.isMe) {
        unawaited(_markOpenConversationRead(event.conversationId));
      }
    } else if (event is ChatRealtimeMessageDeleted &&
        event.conversationId == conversationId) {
      if (!mounted) return;
      setState(() {
        _messages.removeWhere((message) => message.id == event.messageId);
      });
    } else if (event is ChatRealtimeConversationDeleted &&
        event.conversationId == conversationId) {
      if (!mounted) return;
      _realtimeService.setActiveConversation(null);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.conversationDeleted)));
      context.goBack();
    }
  }

  Future<void> _markOpenConversationRead(String conversationId) async {
    try {
      await context.read<MessagingRepository>().markConversationRead(
        conversationId,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  void _updatePolling() {
    final shouldPoll =
        _realtimeService.isEnabled &&
        !_realtimeService.isConnected &&
        _conversationId != null;
    if (!shouldPoll) {
      _pollTimer?.cancel();
      _pollTimer = null;
      return;
    }
    _pollTimer ??= Timer.periodic(
      const Duration(seconds: 5),
      (_) => _pollMessages(),
    );
  }

  Future<void> _pollMessages() async {
    final conversationId = _conversationId;
    if (_isPolling || _isLoading || _isSending || conversationId == null) {
      return;
    }
    _isPolling = true;
    try {
      final messages = await context.read<MessagingRepository>().fetchMessages(
        conversationId,
      );
      if (!mounted) return;
      final currentUserId = context.read<AuthBloc>().state.session?.user.id;
      setState(() {
        final optimistic = _messages
            .where((message) => message.id.startsWith('local-'))
            .toList();
        _messages = [
          ...messages.map(
            (message) => message.copyWith(
              isMe:
                  message.isMe ||
                  currentUserId != null && message.senderId == currentUserId,
              isRead: message.isMe || message.senderId == currentUserId,
            ),
          ),
          ...optimistic,
        ];
      });
      _pollErrorShown = false;
    } catch (error) {
      if (mounted && !_pollErrorShown) {
        _pollErrorShown = true;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.localizedApiError(error))),
        );
      }
    } finally {
      _isPolling = false;
    }
  }

  String _sendErrorText(Object error) {
    if (error is! ApiException) return context.l10n.localizedApiError(error);
    final reason = error.apiError?.error?.trim();
    final message = reason?.isNotEmpty == true
        ? reason!
        : error.message.trim().isEmpty
        ? context.l10n.localizedApiError(error)
        : error.message.trim();
    final details = error.apiError?.details;
    return [
      if (error.statusCode != null) 'HTTP ${error.statusCode}',
      if (error.code?.isNotEmpty == true) error.code!,
      message,
      if (details?.isNotEmpty == true) details!.join('; '),
    ].where((part) => part.isNotEmpty).join(': ');
  }

  void _deleteSelectedMessages() {
    if (!_canDeleteSelectedMessages) return;
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: const Color(0xFF1E2638),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedMessageIds.length == 1
                      ? context.l10n.messageDeleteOwn
                      : context.l10n.deleteSelectedMessages,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  context.l10n.chatSelectedDeleteCount(
                    _selectedMessageIds.length,
                  ),
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: Colors.grey.shade400,
                  ),
                ),
                SizedBox(height: 24.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Text(
                        context.l10n.cancel,
                        style: TextStyle(
                          color: Colors.grey.shade300,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(width: 24.w),
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        _performDeleteMessages();
                      },
                      child: Text(
                        context.l10n.delete,
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _performDeleteMessages() async {
    final conversationId = _conversationId;
    if (conversationId == null) return;
    final messageIds = _selectedMessageIds.toList();
    try {
      await context.read<MessagingRepository>().deleteMessages(
        conversationId,
        messageIds,
      );
      if (!mounted) return;
      setState(() {
        _messages.removeWhere((message) => messageIds.contains(message.id));
        _exitSelectionMode();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  bool get _canDeleteSelectedMessages {
    if (_selectedMessageIds.isEmpty) return false;
    final selected = _messages
        .where((message) => _selectedMessageIds.contains(message.id))
        .toList();
    return selected.length == _selectedMessageIds.length &&
        selected.every(
          (message) => message.isMe && !message.id.startsWith('local-'),
        );
  }

  void _copySelectedMessages() {
    final validTexts = _messages
        .where(
          (msg) =>
              _selectedMessageIds.contains(msg.id) &&
              msg.type == MessageType.text &&
              msg.text.trim().isNotEmpty,
        )
        .map((msg) => msg.text)
        .toList();

    if (validTexts.isEmpty) {
      _showCustomSnackBar(context.l10n.chatNoTextToCopy);
      return;
    }

    final copiedText = validTexts.join('\n\n');
    Clipboard.setData(ClipboardData(text: copiedText));

    final count = validTexts.length;
    _showCustomSnackBar(context.l10n.chatCopiedMessageCount(count));
    _exitSelectionMode();
  }

  void _replyToMessage() {
    if (_selectedMessageIds.length != 1) {
      _showCustomSnackBar(context.l10n.chatSelectOneToReply);
      return;
    }

    final selectedId = _selectedMessageIds.first;
    final selectedMessage = _messages.firstWhere((msg) => msg.id == selectedId);

    if (selectedMessage.type == MessageType.deleted) {
      _showCustomSnackBar(context.l10n.chatReplyDeletedMessage);
      return;
    }

    final replyPreviewText = selectedMessage.text.isNotEmpty
        ? selectedMessage.text
        : (selectedMessage.imageUrl != null
              ? context.l10n.chatImagePlaceholder
              : '');

    _messageController.text = '“ $replyPreviewText ”\n';
    _messageController.selection = TextSelection.fromPosition(
      TextPosition(offset: _messageController.text.length),
    );

    _exitSelectionMode();
  }

  void _clearChatHistory() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF1E2638),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.deleteConversation,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                context.l10n.messagesDeletedPermanently,
                style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade400),
              ),
              SizedBox(height: 24.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Text(
                      context.l10n.cancel,
                      style: TextStyle(
                        color: Colors.grey.shade300,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(width: 24.w),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      _clearConversation();
                    },
                    child: Text(
                      context.l10n.delete,
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _clearConversation() async {
    final conversationId = _conversationId;
    if (conversationId == null) return;
    try {
      // TODO(api): No clear-chat endpoint; this action remains disabled.
      throw UnsupportedError('Clearing a chat is not supported by the API.');
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  void _showOptionsMenu(BuildContext context) {
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(100.w, 80.h, 16.w, 0),
      color: const Color(0xFF1E2838),
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      items: [
        PopupMenuItem<String>(
          value: 'block',
          child: Row(
            children: [
              Icon(Icons.person_off_outlined, color: Colors.white, size: 18.sp),
              SizedBox(width: 12.w),
              Text(
                _isBlocked ? context.l10n.unblockUser : context.l10n.blockUser,
                style: TextStyle(color: Colors.white, fontSize: 13.sp),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<String>(
          value: 'report',
          child: Row(
            children: [
              Icon(Icons.outlined_flag, color: Colors.white, size: 18.sp),
              SizedBox(width: 12.w),
              Text(
                context.l10n.reportUser,
                style: TextStyle(color: Colors.white, fontSize: 13.sp),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<String>(
          value: 'clear',
          enabled: false, // TODO(api): No clear-chat endpoint.
          child: Row(
            children: [
              Icon(Icons.delete_outline, color: Colors.white, size: 18.sp),
              SizedBox(width: 12.w),
              Text(
                context.l10n.conversationDeleted,
                style: TextStyle(color: Colors.white, fontSize: 13.sp),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<String>(
          value: 'mute',
          child: Row(
            children: [
              Icon(
                _isMuted
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                color: Colors.white,
                size: 18.sp,
              ),
              SizedBox(width: 12.w),
              Text(
                _isMuted
                    ? context.l10n.enableNotifications
                    : context.l10n.disableNotifications,
                style: TextStyle(color: Colors.white, fontSize: 13.sp),
              ),
            ],
          ),
        ),
      ],
    ).then((selected) {
      if (!context.mounted || selected == null) return;

      switch (selected) {
        case 'block':
          _toggleBlockedUser();
          break;
        case 'report':
          _reportUser();
          break;
        case 'clear':
          _clearChatHistory();
          break;
        case 'mute':
          _toggleMutedConversation();
          break;
      }
    });
  }

  Future<void> _toggleBlockedUser() async {
    final userId = widget.sellerId ?? _conversation?.participantId;
    if (userId == null || userId.isEmpty) return;
    final shouldBlock = !_isBlocked;
    try {
      final repository = context.read<EngagementRepository>();
      if (shouldBlock) {
        await repository.blockUser(userId);
      } else {
        await repository.unblockUser(userId);
      }
      if (!mounted) return;
      setState(() => _isBlocked = shouldBlock);
      _showCustomSnackBar(
        shouldBlock ? context.l10n.userBlocked : context.l10n.userUnblocked,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  Future<void> _reportUser() async {
    final userId = widget.sellerId ?? _conversation?.participantId;
    if (userId == null || userId.isEmpty) return;
    try {
      await context.read<EngagementRepository>().reportUser(
        userId: userId,
        request: const ReportRequest(reason: ReportReason.other),
      );
      if (mounted) _showCustomSnackBar(context.l10n.userReportSubmitted);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  Future<void> _toggleMutedConversation() async {
    final conversationId = _conversationId;
    if (conversationId == null) return;
    final shouldMute = !_isMuted;
    try {
      await context.read<MessagingRepository>().setConversationMuted(
        conversationId,
        shouldMute,
      );
      if (!mounted) return;
      setState(() => _isMuted = shouldMute);
      _showCustomSnackBar(
        shouldMute
            ? context.l10n.notificationsDisabled
            : context.l10n.notificationsEnabled,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.localizedApiError(error))),
      );
    }
  }

  void _showCustomSnackBar(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        margin: EdgeInsets.only(bottom: 20.h, left: 16.w, right: 16.w),
        content: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2838),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: AppColor.activeColor.withValues(alpha: 0.5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: AppColor.activeColor,
                size: 20.sp,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: AppBar(
        backgroundColor: AppColor.primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20.sp,
          ),
          onPressed: () {
            if (_isSelectionMode) {
              _exitSelectionMode();
            } else {
              context.goBack();
            }
          },
        ),
        title: _isSelectionMode
            ? Text(
                '${_selectedMessageIds.length}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                ),
              )
            : Row(
                children: [
                  CircleAvatar(
                    radius: 18.r,
                    backgroundColor: const Color(0xFF263042),
                    backgroundImage: _avatarProvider,
                    child: _avatarProvider == null
                        ? const Icon(Icons.person, color: Colors.white70)
                        : null,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      _conversation?.participantName.isNotEmpty == true
                          ? _conversation!.participantName
                          : widget.userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
        actions: _isSelectionMode || _isOwnConversation
            ? []
            : [
                Tooltip(
                  message: _callResolution.phones.isEmpty
                      ? context.l10n.phoneNumberUnavailable
                      : '',
                  child: IconButton(
                    key: const ValueKey('chatCallButton'),
                    onPressed: _callResolution.phones.isNotEmpty
                        ? _callOtherUser
                        : null,
                    icon: Icon(
                      _isResolvingPhone
                          ? Icons.more_horiz
                          : Icons.phone_outlined,
                      color: _callResolution.phones.isNotEmpty
                          ? Colors.lightBlueAccent
                          : Colors.white38,
                      size: 22.sp,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.more_vert, color: Colors.grey, size: 22.sp),
                  onPressed: () => _showOptionsMenu(context),
                ),
              ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Divider(color: AppColor.bgElavated, thickness: 1),
            if ((_conversation?.listingId ?? widget.listingId) != null)
              _buildListingContext(),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColor.activeColor,
                      ),
                    )
                  : _loadError != null
                  ? Center(
                      child: TextButton(
                        onPressed: _loadConversation,
                        child: Text(
                          context.l10n.localizedApiError(_loadError!),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : _messages.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.w),
                        child: Text(
                          context.l10n.noMessages,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 13.sp,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 12.h,
                      ),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        final isSelected = _selectedMessageIds.contains(
                          message.id,
                        );

                        return GestureDetector(
                          onLongPress: () {
                            if (message.type != MessageType.deleted) {
                              _toggleMessageSelection(message.id);
                            }
                          },
                          onTap: _isSelectionMode
                              ? () {
                                  if (message.type != MessageType.deleted) {
                                    _toggleMessageSelection(message.id);
                                  }
                                }
                              : null,
                          child: Stack(
                            children: [
                              _buildMessageBubble(message, isSelected),
                              if (isSelected)
                                Positioned(
                                  right: 0,
                                  top: 8.h,
                                  child: Container(
                                    width: 24.r,
                                    height: 24.r,
                                    decoration: const BoxDecoration(
                                      color: AppColor.activeColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 14.sp,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            if (_isSelectionMode) _buildSelectionActionBar(),
            if (!_isOwnConversation &&
                (_conversationId != null ||
                    widget.sellerId?.isNotEmpty == true))
              _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildListingContext() {
    final image = _conversation?.listingImage ?? widget.listingImage;
    final listingTitle =
        _conversation?.listingTitle ?? widget.listingTitle ?? '';
    final listingPrice = _conversation?.listingPrice ?? widget.listingPrice;
    return Container(
      margin: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 8.h),
      padding: EdgeInsets.all(9.w),
      decoration: BoxDecoration(
        color: const Color(0xFF1A202A),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColor.bgElavated),
      ),
      child: Row(
        children: [
          if (image != null && image.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(8.r),
              child: Image(
                image: image.startsWith('http')
                    ? NetworkImage(image)
                    : AssetImage(image) as ImageProvider,
                width: 42.w,
                height: 42.w,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _listingImagePlaceholder(),
              ),
            )
          else
            _listingImagePlaceholder(),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.aboutListing,
                  style: TextStyle(color: Colors.white54, fontSize: 10.sp),
                ),
                SizedBox(height: 2.h),
                Text(
                  listingTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 12.sp),
                ),
              ],
            ),
          ),
          if (listingPrice?.isNotEmpty == true) ...[
            SizedBox(width: 8.w),
            Text(
              listingPrice!,
              style: TextStyle(
                color: AppColor.activeColor,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  ImageProvider? get _avatarProvider {
    final avatar = widget.userAvatar;
    if (avatar == null || avatar.isEmpty) return null;
    return avatar.startsWith('http')
        ? NetworkImage(avatar)
        : AssetImage(avatar);
  }

  Widget _listingImagePlaceholder() {
    return Container(
      width: 42.w,
      height: 42.w,
      decoration: BoxDecoration(
        color: const Color(0xFF263042),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: const Icon(Icons.inventory_2_outlined, color: Colors.white54),
    );
  }

  Widget _buildSelectionActionBar() {
    final bool canReply = _selectedMessageIds.length == 1;
    final canDelete = _canDeleteSelectedMessages;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      color: const Color(0xFF1E2838),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildActionButton(
            icon: Icons.content_copy,
            label: context.l10n.copy,
            onTap: _copySelectedMessages,
          ),
          _buildActionButton(
            icon: Icons.reply,
            label: context.l10n.reply,
            onTap: _replyToMessage,
            isDisabled: !canReply,
          ),
          _buildActionButton(
            icon: Icons.delete_outline,
            label: _selectedMessageIds.length == 1
                ? context.l10n.messageDeleteOwn
                : context.l10n.messageDeleteSelected,
            onTap: _deleteSelectedMessages,
            isDelete: true,
            isDisabled: !canDelete,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDelete = false,
    bool isDisabled = false,
  }) {
    final Color activeThemeColor = isDelete
        ? Colors.redAccent
        : AppColor.activeColor;
    final Color displayColor = isDisabled
        ? Colors.grey.shade600
        : activeThemeColor;

    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: displayColor, size: 24.sp),
          SizedBox(height: 4.h),
          Text(
            label,
            style: TextStyle(
              color: displayColor,
              fontSize: 12.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessageModel message, bool isSelected) {
    final sendError = _failedMessageErrors[message.id];
    if (message.type == MessageType.deleted) {
      return Align(
        alignment: message.isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: EdgeInsets.only(bottom: 8.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: const Color(0xFF0F587D),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.block, color: Colors.white70, size: 16.sp),
              SizedBox(width: 6.w),
              Text(
                context.l10n.deletedMessage,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13.sp,
                  fontStyle: FontStyle.italic,
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                message.time,
                style: TextStyle(color: Colors.white54, fontSize: 10.sp),
              ),
              SizedBox(width: 4.w),
              Icon(Icons.done_all, color: Colors.lightBlueAccent, size: 14.sp),
            ],
          ),
        ),
      );
    }

    if (message.type == MessageType.image) {
      return Align(
        alignment: message.isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 220.w,
          margin: EdgeInsets.only(bottom: 8.h),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColor.activeColor.withValues(alpha: 0.7)
                : (message.isMe
                      ? AppColor.activeColor
                      : const Color(0xFF1E2838)),
            borderRadius: BorderRadius.circular(16.r),
            border: isSelected
                ? Border.all(color: AppColor.activeColor, width: 2)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
                child: Image.network(
                  message.imageUrl!,
                  height: 240.h,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.time,
                      style: TextStyle(color: Colors.white70, fontSize: 10.sp),
                    ),
                    SizedBox(width: 4.w),
                    Icon(Icons.done_all, color: Colors.white, size: 14.sp),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: message.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: 0.75.sw),
        margin: EdgeInsets.only(bottom: 8.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColor.activeColor.withValues(alpha: 0.7)
              : (message.isMe ? AppColor.activeColor : const Color(0xFF1E2838)),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16.r),
            topRight: Radius.circular(16.r),
            bottomLeft: message.isMe ? Radius.circular(16.r) : Radius.zero,
            bottomRight: message.isMe ? Radius.zero : Radius.circular(16.r),
          ),
          border: isSelected
              ? Border.all(color: AppColor.activeColor, width: 2)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message.text,
              style: TextStyle(
                color: Colors.white,
                fontSize: 13.sp,
                height: 1.3,
              ),
            ),
            SizedBox(height: 4.h),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.time,
                  style: TextStyle(color: Colors.white70, fontSize: 10.sp),
                ),
                if (message.isMe) ...[
                  SizedBox(width: 4.w),
                  Icon(Icons.done_all, color: Colors.white, size: 14.sp),
                ],
              ],
            ),
            if (sendError != null) ...[
              SizedBox(height: 6.h),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 0.7.sw),
                child: Text(
                  _sendErrorText(sendError),
                  style: TextStyle(color: Colors.white70, fontSize: 10.sp),
                  textAlign: TextAlign.right,
                ),
              ),
              TextButton.icon(
                key: ValueKey('retry-${message.id}'),
                onPressed: _isSending
                    ? null
                    : () => _sendMessage(retryMessageId: message.id),
                icon: Icon(Icons.refresh, size: 14.sp),
                label: Text(context.l10n.retry),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ] else if (_sendingMessageId == message.id) ...[
              SizedBox(height: 6.h),
              SizedBox(
                width: 14.r,
                height: 14.r,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: AppColor.bgSecondary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: const BoxDecoration(
              color: Color(0xFF1E2838),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.camera_alt_outlined,
              color: Colors.white,
              size: 20.sp,
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: TextField(
              key: const ValueKey('chatMessageInput'),
              controller: _messageController,
              maxLines: 1,
              maxLength: 2000,
              buildCounter:
                  (
                    _, {
                    required currentLength,
                    required isFocused,
                    required maxLength,
                  }) => null,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _sendMessage(),
              style: TextStyle(color: Colors.white, fontSize: 14.sp),
              decoration: InputDecoration(
                hintText: context.l10n.message,
                hintStyle: const TextStyle(color: Colors.grey),
                border: InputBorder.none,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          IconButton(
            key: const ValueKey('chatSendButton'),
            onPressed:
                _messageController.text.trim().isEmpty ||
                    _messageController.text.runes.length > 2000 ||
                    _isLoading ||
                    _isSending ||
                    _isOwnConversation
                ? null
                : _sendMessage,
            icon: Icon(
              Icons.send_rounded,
              color:
                  _messageController.text.trim().isEmpty ||
                      _isLoading ||
                      _isSending ||
                      _isOwnConversation
                  ? Colors.white38
                  : Colors.white,
              size: 18.sp,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _realtimeSubscription?.cancel();
    _connectionSubscription?.cancel();
    if (_realtimeService.activeConversationId == _conversationId) {
      _realtimeService.setActiveConversation(null);
    }
    _messageController.dispose();
    super.dispose();
  }
}
