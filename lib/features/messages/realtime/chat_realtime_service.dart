import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_event.dart';

class ChatRealtimeService {
  ChatRealtimeService(this._client, {this.enabled = true});

  ChatRealtimeService.disabled() : _client = null, enabled = false;

  final ApiClient? _client;
  final bool enabled;
  final _eventsController = StreamController<ChatRealtimeEvent>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  String? _requestedUserId;
  String? _activeUserId;
  String? _activeConversationId;
  bool _foreground = true;
  bool _connected = false;
  int _generation = 0;
  CancelToken? _cancelToken;
  Future<void>? _runFuture;

  Stream<ChatRealtimeEvent> get events => _eventsController.stream;
  Stream<bool> get connectionStates => _connectionController.stream;
  bool get isConnected => _connected;
  bool get isEnabled => enabled;
  String? get activeConversationId => _activeConversationId;

  void setUser(String? userId) {
    _requestedUserId = userId;
    _reconcile();
  }

  void setForeground(bool foreground) {
    _foreground = foreground;
    _reconcile();
  }

  void setActiveConversation(String? conversationId) {
    _activeConversationId = conversationId;
  }

  void _reconcile() {
    final desiredUserId = enabled && _foreground ? _requestedUserId : null;
    if (desiredUserId == _activeUserId &&
        (desiredUserId == null || _runFuture != null)) {
      return;
    }

    _generation++;
    _cancelToken?.cancel('Chat event stream stopped.');
    _cancelToken = null;
    _setConnected(false);
    _activeUserId = desiredUserId;
    _runFuture = null;
    if (desiredUserId != null) {
      final generation = _generation;
      _runFuture = _run(generation);
    }
  }

  Future<void> _run(int generation) async {
    final client = _client;
    if (client == null) return;
    var retrySeconds = 1;
    while (generation == _generation && _activeUserId != null) {
      final cancelToken = CancelToken();
      _cancelToken = cancelToken;
      try {
        final response = await client.getEventStream(
          '/events',
          cancelToken: cancelToken,
        );
        if (response.statusCode == null ||
            response.statusCode! < 200 ||
            response.statusCode! >= 300) {
          throw StateError('Unexpected event-stream response.');
        }
        final body = response.data;
        if (body == null) throw StateError('Event stream has no body.');
        _setConnected(true);
        retrySeconds = 1;
        final parser = ChatSseParser(mediaOrigin: client.mediaOrigin);
        await for (final chunk
            in body.stream
                .cast<List<int>>()
                .transform(utf8.decoder)
                .timeout(const Duration(seconds: 60))) {
          if (generation != _generation) break;
          for (final event in parser.add(chunk)) {
            if (!_eventsController.isClosed) _eventsController.add(event);
          }
        }
        if (generation == _generation) {
          throw StateError('Event stream closed.');
        }
      } catch (_) {
        if (generation != _generation || cancelToken.isCancelled) break;
        _setConnected(false);
        await Future<void>.delayed(Duration(seconds: retrySeconds));
        retrySeconds = (retrySeconds * 2).clamp(1, 30).toInt();
      } finally {
        if (identical(_cancelToken, cancelToken)) _cancelToken = null;
      }
    }
    if (generation == _generation) {
      _activeUserId = null;
      _runFuture = null;
    }
  }

  void _setConnected(bool value) {
    if (_connected == value) return;
    _connected = value;
    if (!_connectionController.isClosed) _connectionController.add(value);
  }

  Future<void> dispose() async {
    _generation++;
    _cancelToken?.cancel('Chat event service disposed.');
    _setConnected(false);
    await _eventsController.close();
    await _connectionController.close();
  }
}
