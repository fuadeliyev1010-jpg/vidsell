import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_service.dart';

class ChatRealtimeLifecycle extends StatefulWidget {
  const ChatRealtimeLifecycle({
    required this.service,
    required this.child,
    super.key,
  });

  final ChatRealtimeService service;
  final Widget child;

  @override
  State<ChatRealtimeLifecycle> createState() => _ChatRealtimeLifecycleState();
}

class _ChatRealtimeLifecycleState extends State<ChatRealtimeLifecycle>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.service.setForeground(
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncUser(context.read<AuthBloc>().state);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground) {
      _syncUser(context.read<AuthBloc>().state);
      widget.service.setForeground(true);
    } else {
      widget.service.setForeground(false);
    }
  }

  void _syncUser(AuthState state) {
    widget.service.setUser(
      state.status == AuthStatus.authenticated ? state.session?.user.id : null,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.service.setUser(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    listenWhen: (previous, current) =>
        previous.status != current.status ||
        previous.session?.user.id != current.session?.user.id,
    listener: (context, state) => _syncUser(state),
    child: widget.child,
  );
}
