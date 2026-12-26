import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/api_exception.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_event.dart';

class ChatRealtimeService {
  static const _retryDelays = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 20),
    Duration(seconds: 30),
    Duration(seconds: 60),
  ];

  ChatRealtimeService(this._client, {this.enabled = true});

  ChatRealtimeService.disabled() : _client = null, enabled = false;

  static int _activeStreamCount = 0;

  final ApiClient? _client;
  final bool enabled;
  final _eventsController = StreamController<ChatRealtimeEvent>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  String? _requestedUserId;
  String? _activeUserId;
  String? _activeConversationId;
  bool _foreground = true;
  bool _connected = false;
  bool _hasActiveStream = false;
  int _generation = 0;
  CancelToken? _cancelToken;
  Future<void>? _runFuture;
  StreamSubscription<String>? _streamSubscription;
  Completer<void>? _streamCompletion;
  Timer? _backoffTimer;
  Completer<void>? _backoffCompletion;

  Stream<ChatRealtimeEvent> get events => _eventsController.stream;
  Stream<bool> get connectionStates => _connectionController.stream;
  bool get isConnected => _connected;
  bool get isEnabled => enabled;
  String? get activeConversationId => _activeConversationId;

  void start(String userId) => setUser(userId);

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
    final desiredUserId = enabled && _client != null && _foreground
        ? _requestedUserId
        : null;
    if (desiredUserId == _activeUserId) {
      if (desiredUserId != null && _runFuture == null) {
        _launchRun(null, _generation);
      }
      return;
    }

    final previousRun = _runFuture;
    final generation = ++_generation;
    _activeUserId = desiredUserId;
    _setConnected(false);
    _cancelCurrentAttempt();
    if (desiredUserId != null) {
      _launchRun(previousRun, generation);
    }
  }

  void _launchRun(Future<void>? previousRun, int generation) {
    late final Future<void> runFuture;
    runFuture = _startRun(previousRun, generation).whenComplete(() {
      if (!identical(_runFuture, runFuture)) return;
      _runFuture = null;
      if (generation == _generation && _activeUserId != null) {
        _reconcile();
      }
    });
    _runFuture = runFuture;
  }

  Future<void> _startRun(Future<void>? previousRun, int generation) async {
    if (previousRun != null) {
      try {
        await previousRun;
      } catch (error) {
        _log('previous stream shutdown failed: ${error.runtimeType}');
      }
    }
    if (_isCurrent(generation)) await _run(generation);
  }

  Future<void> _run(int generation) async {
    final client = _client;
    if (client == null) return;

    var retryAttempt = 0;
    while (_isCurrent(generation)) {
      final cancelToken = CancelToken();
      _cancelToken = cancelToken;
      try {
        final response = await client.getEventStream(
          '/events',
          cancelToken: cancelToken,
          connectTimeout: const Duration(seconds: 10),
        );
        if (!_isCurrent(generation) || cancelToken.isCancelled) {
          final body = response.data;
          if (body != null) {
            await body.stream.listen(null).cancel();
          }
          break;
        }

        final body = response.data;
        if (response.statusCode == 429) {
          if (body != null) await body.stream.listen(null).cancel();
        } else {
          if (body == null) throw StateError('Event stream has no body.');

          retryAttempt = 0;
          _setStreamActive(true);
          _setConnected(true);
          final parser = ChatSseParser(mediaOrigin: client.mediaOrigin);
          final done = Completer<void>();
          _streamCompletion = done;
          final subscription = body.stream
              .cast<List<int>>()
              .transform(utf8.decoder)
              .timeout(const Duration(seconds: 60))
              .listen(
                (chunk) {
                  if (!_isCurrent(generation)) return;
                  for (final event in parser.add(chunk)) {
                    if (!_eventsController.isClosed) {
                      _eventsController.add(event);
                    }
                  }
                },
                onError: (Object error, StackTrace stackTrace) {
                  if (!done.isCompleted) done.completeError(error, stackTrace);
                },
                onDone: () {
                  if (!done.isCompleted) done.complete();
                },
                cancelOnError: true,
              );
          _streamSubscription = subscription;
          try {
            await done.future;
          } finally {
            if (identical(_streamSubscription, subscription)) {
              _streamSubscription = null;
            }
            if (identical(_streamCompletion, done)) _streamCompletion = null;
            await subscription.cancel();
          }
          if (_isCurrent(generation) && !cancelToken.isCancelled) {
            throw StateError('Event stream closed.');
          }
        }
      } on ApiException catch (error) {
        if (!_isCurrent(generation) || cancelToken.isCancelled) break;
        if (error.statusCode == 401) {
          try {
            await client.refreshTokenManually();
          } on Exception catch (refreshError) {
            _log(
              'session refresh after event-stream 401 failed: '
              '${refreshError.runtimeType}',
            );
          }
        }
      } catch (error) {
        if (!_isCurrent(generation) || cancelToken.isCancelled) break;
        _log('event stream failed: ${error.runtimeType}');
      } finally {
        _setConnected(false);
        if (_hasActiveStream) _setStreamActive(false);
        if (identical(_cancelToken, cancelToken)) _cancelToken = null;
      }

      if (!_isCurrent(generation)) break;
      await _waitBeforeRetry(_retryDelays[retryAttempt], generation);
      if (retryAttempt < _retryDelays.length - 1) retryAttempt++;
    }
  }

  Future<void> _waitBeforeRetry(Duration delay, int generation) async {
    if (!_isCurrent(generation)) return;
    final completion = Completer<void>();
    _backoffCompletion = completion;
    _backoffTimer = Timer(delay, () {
      if (!completion.isCompleted) completion.complete();
    });
    await completion.future;
    if (identical(_backoffCompletion, completion)) {
      _backoffCompletion = null;
      _backoffTimer = null;
    }
  }

  void _cancelCurrentAttempt() {
    _cancelToken?.cancel('Chat event stream stopped.');
    final streamCompletion = _streamCompletion;
    if (streamCompletion != null && !streamCompletion.isCompleted) {
      streamCompletion.complete();
    }
    _backoffTimer?.cancel();
    _backoffTimer = null;
    final backoffCompletion = _backoffCompletion;
    _backoffCompletion = null;
    if (backoffCompletion != null && !backoffCompletion.isCompleted) {
      backoffCompletion.complete();
    }
  }

  bool _isCurrent(int generation) =>
      enabled &&
      generation == _generation &&
      _activeUserId != null &&
      _foreground;

  void _setStreamActive(bool active) {
    if (_hasActiveStream == active) return;
    _hasActiveStream = active;
    _activeStreamCount += active ? 1 : -1;
    if (_activeStreamCount < 0) _activeStreamCount = 0;
    if (kDebugMode) {
      debugPrint(
        '[ChatRealtimeService] active event streams=$_activeStreamCount',
      );
    }
  }

  void _setConnected(bool value) {
    if (_connected == value) return;
    _connected = value;
    if (!_connectionController.isClosed) _connectionController.add(value);
  }

  void _log(String message) {
    if (kDebugMode) debugPrint('[ChatRealtimeService] $message');
  }

  Future<void> dispose() async {
    _requestedUserId = null;
    _foreground = false;
    _reconcile();
    final runFuture = _runFuture;
    if (runFuture != null) await runFuture;
    _setConnected(false);
    await _eventsController.close();
    await _connectionController.close();
  }
}
