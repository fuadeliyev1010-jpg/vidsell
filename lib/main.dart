import 'package:vidsell/features/discover/repositories/marketplace_api.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/features/notifications/push_ui.dart';
import 'package:vidsell/features/notifications/push_service.dart';
import 'package:vidsell/features/notifications/push_transport.dart';
import 'package:vidsell/features/messages/pages/notification_page.dart';
import 'dart:async';
import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:vidsell/core/state/app_navigation_cubit.dart';
import 'package:vidsell/core/state/app_locale_cubit.dart';
import 'package:vidsell/core/state/app_runtime_cubit.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/constants/app_theme.dart';
import 'package:vidsell/core/config/app_environment.dart';
import 'package:vidsell/core/config/feature_flags.dart';
import 'package:vidsell/core/di/app_dependencies.dart';
import 'package:vidsell/core/network/api_client.dart';
import 'package:vidsell/core/network/image_upload_repository.dart';
import 'package:vidsell/core/widgets/app_runtime_overlay.dart';
import 'package:vidsell/features/auth/bloc/auth_bloc.dart';
import 'package:vidsell/features/auth/repositories/auth_repository.dart';
import 'package:vidsell/features/home/repositories/home_repository.dart';
import 'package:vidsell/features/home/repositories/listing_detail_repository.dart';
import 'package:vidsell/features/new_listing/repositories/video_library.dart';
import 'package:vidsell/features/new_listing/repositories/listing_repository.dart';
import 'package:vidsell/features/new_listing/repositories/promotion_repository.dart';
import 'package:vidsell/features/cabinet/repositories/profile_repository.dart';
import 'package:vidsell/features/cabinet/repositories/wallet_repository.dart';
import 'package:vidsell/features/cabinet/repositories/payment_provider.dart';
import 'package:vidsell/features/cabinet/repositories/user_listing_repository.dart';
import 'package:vidsell/features/cabinet/repositories/status_count_repository.dart';
import 'package:vidsell/features/discover/repositories/business_repository.dart';
import 'package:vidsell/features/discover/repositories/city_repository.dart';
import 'package:vidsell/features/discover/repositories/subcategory_repository.dart';
import 'package:vidsell/features/discover/repositories/engagement_repository.dart';
import 'package:vidsell/features/discover/repositories/search_repository.dart';
import 'package:vidsell/features/messages/repositories/messaging_repository.dart';
import 'package:vidsell/features/cabinet/repositories/account_actions_repository.dart';
import 'package:vidsell/features/auth/repositories/device_repository.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_lifecycle.dart';
import 'package:vidsell/features/messages/realtime/chat_realtime_service.dart';
import 'package:vidsell/features/discover/bloc/favorites_cubit.dart';
import 'package:vidsell/features/discover/bloc/following_cubit.dart';
import 'package:vidsell/l10n/app_localizations.dart';
import 'package:vidsell/core/pager/app_router.dart';

void main() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  ErrorWidget.builder = (_) => const _ApplicationErrorPage();
  runZonedGuarded(
    () => runApp(
      DevicePreview(
        enabled: !kReleaseMode,
        builder: (context) => const MyApp(),
      ),
    ),
    (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'vidsell',
          context: ErrorDescription('uncaught application error'),
        ),
      );
    },
  );
}

class _ApplicationErrorPage extends StatelessWidget {
  const _ApplicationErrorPage();

  @override
  Widget build(BuildContext context) {
    final message =
        AppLocalizations.of(context)?.appError ?? 'Something went wrong.';
    return ColoredBox(
      color: AppColor.primaryColor,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColor.bgSecondary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppColor.activeColor,
                  size: 36,
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

final GlobalKey<ScaffoldMessengerState> appScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final AppDependencies _dependencies;
  StreamSubscription<({PushEvent event, bool open})>? _pushSubscription;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _banner;

  void _onPush(({PushEvent event, bool open}) delivery) {
    final owner = _dependencies.pushService?.user;
    if (owner == null || !delivery.event.forUser(owner)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _dependencies.pushService?.user != owner) return;
      final context =
          appRouter.routerDelegate.navigatorKey.currentState?.overlay?.context;
      if (context == null) return;
      final event = delivery.event;
      if (delivery.open) {
        unawaited(_openPush(context, event, owner));
        return;
      }
      final l = AppLocalizations.of(context)!;
      final text = [
        event.title,
        event.body,
      ].whereType<String>().where((s) => s.trim().isNotEmpty).join('\n');
      if (_banner != null) {
        appScaffoldMessengerKey.currentState?.removeCurrentSnackBar();
      }
      final banner = appScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            text.isEmpty ? l.notifications : text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(
            label: l.pushOpen,
            onPressed: () => unawaited(_openPush(context, event, owner)),
          ),
        ),
      );
      _banner = banner;
      unawaited(
        banner?.closed.then((_) {
          if (identical(banner, _banner)) _banner = null;
        }),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _openPush(
    BuildContext context,
    PushEvent event,
    String owner,
  ) async {
    if (!context.mounted || _dependencies.pushService?.user != owner) return;
    if (event.notificationId case final id?) {
      try {
        await _dependencies.messagingRepository.markNotificationRead(id);
      } catch (_) {
        /* Opening still works offline. */
      }
    }
    if (!context.mounted || _dependencies.pushService?.user != owner) return;
    final handled = await openNotificationTarget(context, event);
    if (!handled &&
        context.mounted &&
        _dependencies.pushService?.user == owner) {
      await context.goTo<void>(const NotificationsPage());
    }
  }

  @override
  void initState() {
    super.initState();
    _dependencies = AppDependencies();
    _pushSubscription = _dependencies.pushService?.events.listen(_onPush);
    WidgetsBinding.instance.addObserver(this);
    _dependencies.apiClient.onMonetizationDisabled = () {
      _dependencies.featureFlags.disableAll();
      appScaffoldMessengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Bu özellik şu anda kullanılamıyor')),
      );
      unawaited(_refreshFeatureFlags());
    };
    unawaited(_refreshFeatureFlags());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_dependencies.pushService?.sync());
      unawaited(_refreshFeatureFlags());
    }
  }

  Future<void> _refreshFeatureFlags() {
    if (_dependencies.config.useMockBackend) return Future<void>.value();
    return _dependencies.featureFlags.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_pushSubscription?.cancel());
    _dependencies.pushService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (context, child) {
        ScreenUtil.configure(data: MediaQuery.of(context));

        final dependencies = _dependencies;
        return ChangeNotifierProvider<FeatureFlags>.value(
          value: dependencies.featureFlags,
          child: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) =>
                    AuthBloc(repository: dependencies.authRepository)
                      ..add(const AuthStarted()),
              ),
              BlocProvider(create: (_) => AppNavigationCubit()),
              BlocProvider(create: (_) => AppLocaleCubit()),
              BlocProvider(create: (_) => AppRuntimeCubit()),
              BlocProvider(
                create: (_) =>
                    FavoritesCubit(dependencies.engagementRepository),
              ),
              BlocProvider(
                create: (_) =>
                    FollowingCubit(dependencies.engagementRepository),
              ),
            ],
            child: BlocListener<AuthBloc, AuthState>(
              listenWhen: (previous, current) =>
                  previous.status != current.status ||
                  previous.session?.user.id != current.session?.user.id,
              listener: (context, state) {
                if (_banner != null) {
                  appScaffoldMessengerKey.currentState?.removeCurrentSnackBar();
                }
                _banner = null;
                unawaited(
                  dependencies.pushService?.bind(
                    state.status == AuthStatus.authenticated
                        ? state.session?.user.id
                        : null,
                  ),
                );
                final favorites = context.read<FavoritesCubit>();
                final following = context.read<FollowingCubit>();
                if (state.status == AuthStatus.authenticated) {
                  unawaited(_refreshFeatureFlags());
                  favorites.reset();
                  following.reset();
                  unawaited(_loadEngagement(favorites, following));
                } else if (state.status == AuthStatus.unauthenticated) {
                  favorites.reset();
                  following.reset();
                }
              },
              child: MultiRepositoryProvider(
                providers: [
                  if (dependencies.pushService case final push?)
                    RepositoryProvider<PushService>.value(value: push),
                  RepositoryProvider<AccountActionsRepository>.value(
                    value: dependencies.accountActionsRepository,
                  ),
                  RepositoryProvider<DeviceRepository>.value(
                    value: dependencies.deviceRepository,
                  ),
                  RepositoryProvider<ChatRealtimeService>.value(
                    value: dependencies.chatRealtimeService,
                  ),
                  RepositoryProvider<AppConfig>.value(
                    value: dependencies.config,
                  ),
                  if (!dependencies.config.useMockBackend)
                    RepositoryProvider<MarketplaceApi>(
                      create: (_) => MarketplaceApi(dependencies.apiClient),
                    ),
                  RepositoryProvider<ApiClient>.value(
                    value: dependencies.apiClient,
                  ),
                  RepositoryProvider<ImageUploadRepository>.value(
                    value: dependencies.imageUploadRepository,
                  ),
                  RepositoryProvider<AuthRepository>.value(
                    value: dependencies.authRepository,
                  ),
                  RepositoryProvider<HomeRepository>.value(
                    value: dependencies.homeRepository,
                  ),
                  if (dependencies.videoLibrary case final library?)
                    RepositoryProvider<VideoLibrary>.value(value: library),
                  RepositoryProvider<ListingRepository>.value(
                    value: dependencies.listingRepository,
                  ),
                  RepositoryProvider<PromotionRepository>.value(
                    value: dependencies.promotionRepository,
                  ),
                  RepositoryProvider<ListingDetailRepository>.value(
                    value: dependencies.listingDetailRepository,
                  ),
                  RepositoryProvider<UserListingRepository>.value(
                    value: dependencies.userListingRepository,
                  ),
                  RepositoryProvider<StatusCountRepository>.value(
                    value: dependencies.statusCountRepository,
                  ),
                  RepositoryProvider<ProfileRepository>.value(
                    value: dependencies.profileRepository,
                  ),
                  RepositoryProvider<WalletRepository>.value(
                    value: dependencies.walletRepository,
                  ),
                  RepositoryProvider<PaymentProvider>.value(
                    value: dependencies.paymentProvider,
                  ),
                  RepositoryProvider<BusinessRepository>.value(
                    value: dependencies.businessRepository,
                  ),
                  RepositoryProvider<CityRepository>.value(
                    value: dependencies.cityRepository,
                  ),
                  RepositoryProvider<SubcategoryRepository>.value(
                    value: dependencies.subcategoryRepository,
                  ),
                  RepositoryProvider<EngagementRepository>.value(
                    value: dependencies.engagementRepository,
                  ),
                  RepositoryProvider<SearchRepository>.value(
                    value: dependencies.searchRepository,
                  ),
                  RepositoryProvider<MessagingRepository>.value(
                    value: dependencies.messagingRepository,
                  ),
                ],
                child: BlocBuilder<AppLocaleCubit, Locale>(
                  builder: (context, locale) {
                    dependencies.apiClient.setLanguage(locale.languageCode);
                    return ChatRealtimeLifecycle(
                      service: dependencies.chatRealtimeService,
                      child: MaterialApp.router(
                        routerConfig: appRouter,
                        scaffoldMessengerKey: appScaffoldMessengerKey,
                        debugShowCheckedModeBanner: false,
                        theme: AppTheme.darkTheme,
                        darkTheme: AppTheme.darkTheme,
                        themeMode: ThemeMode.dark,
                        locale: locale,
                        supportedLocales: AppLocalizations.supportedLocales,
                        localizationsDelegates:
                            AppLocalizations.localizationsDelegates,
                        builder: (context, child) => AppRuntimeOverlay(
                          child: DevicePreview.appBuilder(context, child),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _loadEngagement(
    FavoritesCubit favorites,
    FollowingCubit following,
  ) async {
    try {
      await Future.wait([favorites.load(), following.load()]);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'engagement state',
          context: ErrorDescription(
            'while loading the signed-in user favorites and followed stores',
          ),
        ),
      );
    }
  }
}
