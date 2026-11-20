import 'dart:async';
import 'dart:convert';

import 'package:appcotasiptv/app/app_dependencies.dart';
import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/app/widgets/top_banner.dart';
import 'package:appcotasiptv/features/account/application/devices_controller.dart';
import 'package:appcotasiptv/features/account/presentation/account_scope.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/iptv/presentation/service_shell.dart';
import 'package:appcotasiptv/features/session/presentation/cotas_account_login_page.dart';
import 'package:appcotasiptv/features/catalog/presentation/content_detail_page.dart';
import 'package:appcotasiptv/features/notifications/domain/inbox_notification.dart';
import 'package:appcotasiptv/features/notifications/presentation/notifications_page.dart';
import 'package:appcotasiptv/features/onboarding/presentation/widgets/brand_intro_overlay.dart';
import 'package:appcotasiptv/core/diagnostics/startup_clock.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:appcotasiptv/core/performance/performance_config.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/features/connection/domain/backend_connection.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';

class CotasApp extends StatefulWidget {
  const CotasApp({
    super.key,
    required this.dependencies,
    this.showOnboardingIntro = true,
  });

  final AppDependencies dependencies;

  /// Logo de apertura (se desactiva en tests).
  final bool showOnboardingIntro;

  @override
  State<CotasApp> createState() => _CotasAppState();
}

class _CotasAppState extends State<CotasApp> with WidgetsBindingObserver {
  bool _wasAuthenticated = false;
  bool _sessionBootstrapped = false;
  bool _introActive = false;
  bool _introFinished = false;
  bool _connectionWasReady = false;
  bool _openingCatalogTap = false;
  bool _cotasLineServices = false;
  bool _heavyStarted = false;
  Future<void>? _activation;
  Timer? _catalogPollTimer;
  Map<String, Object?>? _pendingCatalogTap;
  final Completer<void> _shellReady = Completer<void>();
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

  /// Conserva el logo aunque el login ya esté montado debajo.
  final GlobalKey _introKey = GlobalKey(debugLabel: 'onboarding-intro-overlay');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.dependencies.sessionController.addListener(_onSession);
    widget.dependencies.devicesController.addListener(_onDevicesNotice);
    widget.dependencies.connectionController.addListener(_onConnectionChanged);
    widget.dependencies.iptvController.addListener(_onIptvChanged);
    _introActive = widget.showOnboardingIntro;
    _introFinished = !widget.showOnboardingIntro;
    _bootstrap();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      _catalogPollTimer?.cancel();
      _catalogPollTimer = null;
      return;
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.dependencies.performance.onResume());
      unawaited(
        widget.dependencies.notifications.checkDueReminders(
          widget.dependencies.scheduleController.reminders,
        ),
      );
      if (_wasAuthenticated) {
        unawaited(widget.dependencies.connectionController.check());
        if (_cotasLineServices) {
          _triggerCatalogAnnouncementSync();
          unawaited(
            widget.dependencies.devicesController.refresh(
              silent: true,
              detectRemovals: true,
            ),
          );
        }
      }
      _resetCatalogPollTimer();
    } else if (_wasAuthenticated) {
      _resetCatalogPollTimer();
    }
  }

  void _onConnectionChanged() {
    final ready =
        widget.dependencies.connectionController.phase == ConnectionPhase.ready;
    if (ready && !_connectionWasReady && _cotasLineServices) {
      _triggerCatalogAnnouncementSync();
    }
    _connectionWasReady = ready;
  }

  void _onDevicesNotice() {
    if (widget.dependencies.devicesController.peekPendingNotice() == null) {
      return;
    }
    final ctx = _navKey.currentContext;
    if (ctx == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _onDevicesNotice();
        }
      });
      return;
    }
    final notice = widget.dependencies.devicesController.takePendingNotice();
    if (notice == null) {
      return;
    }
    final kind = switch (notice.kind) {
      DeviceNoticeKind.success => TopBannerKind.success,
      DeviceNoticeKind.info => TopBannerKind.info,
      DeviceNoticeKind.error => TopBannerKind.error,
    };
    showTopBanner(
      ctx,
      message: notice.message,
      kind: kind,
      duration: const Duration(seconds: 5),
    );
    if (widget.dependencies.devicesController.peekPendingNotice() != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _onDevicesNotice();
        }
      });
    }
  }

  void _wireRemoteLogoutAlerts() {
    widget.dependencies.devicesController.onRemoteDeviceLogout = (device) {
      final body = UiText.deviceRemoteLogout(device.deviceName);
      unawaited(
        widget.dependencies.notifications.showSessionAlert(
          title: UiText.deviceRemoteLogoutTitle,
          body: body,
          dedupeKey: device.id,
        ),
      );
      unawaited(
        widget.dependencies.inboxController.add(
          InboxNotification(
            id: 'device-logout-${device.id}',
            title: UiText.deviceRemoteLogoutTitle,
            body: body,
            createdAt: DateTime.now().toUtc(),
            kind: InboxNotificationKind.other,
          ),
        ),
      );
    };
  }

  @override
  void didHaveMemoryPressure() {
    widget.dependencies.performance.onMemoryPressure();
  }

  Future<void> _startHeavy() async {
    if (_heavyStarted) {
      return;
    }
    _heavyStarted = true;
    await Future.wait([
      widget.dependencies.performance.start(),
      widget.dependencies.downloadController.restore(),
    ]);
    StartupClock.mark('heavy-ready');
  }

  void _releaseIntro() {
    if (_shellReady.isCompleted) {
      return;
    }
    if (!mounted) {
      _shellReady.complete();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_shellReady.isCompleted) {
        _shellReady.complete();
      }
    });
  }

  Future<void> _bootstrap() async {
    StartupClock.mark('bootstrap-start');
    // Descargas y perfil de rendimiento corren mientras el logo sigue en pantalla.
    unawaited(_startHeavy());
    try {
      await Future.wait([
        widget.dependencies.preferencesController.load(),
        widget.dependencies.onboardingController.load(),
      ]);
      await widget.dependencies.sessionController.restore();
      widget.dependencies.onboardingController.alignAfterSessionRestore();
      final pending = _activation;
      if (pending != null) {
        await pending;
      }
      if (!mounted) {
        return;
      }
      final session = widget.dependencies.sessionController;
      final authenticated =
          session.phase == SessionPhase.authenticated &&
          session.profile != null;
      if (authenticated) {
        await widget.dependencies.onboardingController
            .ensureCompletedForRestoredSession();
      }
      if (!mounted) {
        return;
      }
      _wasAuthenticated = authenticated;
      setState(() => _sessionBootstrapped = true);
      StartupClock.mark('session-ready');
    } finally {
      _releaseIntro();
    }
    if (!mounted) {
      return;
    }
    // Las notificaciones ya no retrasan el login: el logo cubre esta inicialización.
    await widget.dependencies.notifications.init(
      onCatalogTap: _receiveCatalogNotificationTap,
    );
    await widget.dependencies.notifications.consumeLaunchPayload();
  }

  Future<void> _enterAuthenticated(String accountUserId) async {
    await widget.dependencies.iptvController.restore(accountUserId);
    if (!mounted) {
      return;
    }
    final current = widget.dependencies.sessionController.profile?.id;
    if (current != accountUserId) {
      return;
    }
    await _startSharedServices();
    _onIptvChanged();
  }

  void _onIptvChanged() {
    final ready = widget.dependencies.iptvController.isCotasReady;
    if (ready == _cotasLineServices) {
      return;
    }
    _cotasLineServices = ready;
    if (ready) {
      _startCotasLineServices();
    } else {
      _stopCotasLineServices();
    }
  }

  void _startCotasLineServices() {
    _wireRemoteLogoutAlerts();
    _triggerCatalogAnnouncementSync();
    widget.dependencies.devicesController.startWatching();
    unawaited(widget.dependencies.catalogController.open());
    unawaited(widget.dependencies.progressController.load());
    unawaited(widget.dependencies.scheduleController.loadReminders());
    _resetCatalogPollTimer();
  }

  void _stopCotasLineServices() {
    _catalogPollTimer?.cancel();
    _catalogPollTimer = null;
    widget.dependencies.devicesController.stopWatching();
    widget.dependencies.catalogController.reset();
    widget.dependencies.playbackController.clear();
    widget.dependencies.xtreamCatalogController.reset();
    widget.dependencies.xtreamPlaybackController.clear();
    if (widget.dependencies.sessionController.phase ==
        SessionPhase.authenticated) {
      unawaited(widget.dependencies.sessionController.refreshProfile());
    }
  }

  Future<void> _startSharedServices() async {
    unawaited(
      Future.wait([
        widget.dependencies.preferencesController.syncFromBackend(),
        widget.dependencies.supportController.load(),
        widget.dependencies.inboxController.load(
          userId: widget.dependencies.sessionController.profile?.id,
        ),
      ]).then((_) async {
        await widget.dependencies.inboxController.refreshFromProfile(
          widget.dependencies.sessionController.profile,
        );
        await widget.dependencies.inboxController.syncReminders(
          widget.dependencies.scheduleController.reminders,
        );
        _triggerCatalogAnnouncementSync();
        _openPendingCatalogNotification();
      }),
    );
    try {
      final package = await PackageInfo.fromPlatform();
      String? model;
      try {
        final android = await DeviceInfoPlugin().androidInfo;
        model = '${android.manufacturer} ${android.model}';
      } on Object {
        model = null;
      }
      await widget.dependencies.pushDeviceApi.register(
        platform: 'android',
        appVersion: package.version,
        deviceModel: model,
      );
    } on Object {
      // Push registration is best-effort until backend exists.
    }
  }

  void _onSession() {
    final session = widget.dependencies.sessionController;
    final authenticated =
        session.phase == SessionPhase.authenticated && session.profile != null;
    if (!_wasAuthenticated && authenticated) {
      final accountUserId = session.profile!.id;
      _activation = _enterAuthenticated(accountUserId);
    }
    if (_wasAuthenticated && !authenticated) {
      _activation = null;
      _cotasLineServices = false;
      _pendingCatalogTap = null;
      _catalogPollTimer?.cancel();
      _catalogPollTimer = null;
      widget.dependencies.iptvController.handleAccountEnded();
      widget.dependencies.xtreamCatalogController.reset();
      widget.dependencies.xtreamPlaybackController.clear();
      widget.dependencies.devicesController.stopWatching();
      widget.dependencies.catalogController.reset();
      widget.dependencies.playbackController.clear();
      widget.dependencies.progressController.clear();
      widget.dependencies.scheduleController.clearSearch();
      widget.dependencies.inboxController.clear();
      widget.dependencies.onboardingController.resetForSignedOut();
    }
    _wasAuthenticated = authenticated;
  }

  void _triggerCatalogAnnouncementSync() {
    final profile = widget.dependencies.sessionController.profile;
    if (!_cotasLineServices || profile == null) {
      return;
    }
    unawaited(() async {
      try {
        await widget.dependencies.catalogAnnouncementSync.sync(
          userId: profile.id,
        );
        await widget.dependencies.catalogController.refreshHome();
      } on Object catch (error) {
        debugPrint('cotas catalog notification sync deferred: $error');
      }
    }());
  }

  void _resetCatalogPollTimer() {
    _catalogPollTimer?.cancel();
    if (!_cotasLineServices) {
      return;
    }
    _catalogPollTimer = Timer(const Duration(seconds: 45), () {
      _triggerCatalogAnnouncementSync();
      _resetCatalogPollTimer();
    });
  }

  void _receiveCatalogNotificationTap(String? payload) {
    if (payload == null || payload.isEmpty) {
      return;
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) {
        throw const FormatException(
          'El payload de la notificación no es JSON.',
        );
      }
      _pendingCatalogTap = decoded.map((key, value) => MapEntry('$key', value));
      _openPendingCatalogNotification();
    } on Object catch (error) {
      debugPrint('cotas catalog notification payload rejected: $error');
    }
  }

  void _openPendingCatalogNotification() {
    final payload = _pendingCatalogTap;
    final navigator = _navKey.currentState;
    if (payload == null ||
        navigator == null ||
        !_wasAuthenticated ||
        !_sessionBootstrapped ||
        _openingCatalogTap) {
      return;
    }
    _openingCatalogTap = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_wasAuthenticated) {
        _openingCatalogTap = false;
        return;
      }
      final pending = _pendingCatalogTap;
      _pendingCatalogTap = null;
      _openingCatalogTap = false;
      if (pending == null) {
        return;
      }
      if (pending['screen'] == 'notifications') {
        navigator.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => NotificationsPage(
              inbox: widget.dependencies.inboxController,
              catalogRepository: widget.dependencies.catalogRepository,
            ),
          ),
        );
        return;
      }

      final type = CatalogAnnouncementType.parse(
        pending['type'] is String ? pending['type'] as String : null,
      );
      final contentId = pending['contentId'] as String?;
      if (type == null || contentId == null || contentId.isEmpty) {
        debugPrint('cotas catalog notification payload is incomplete');
        return;
      }
      final seriesId = pending['seriesId'] as String?;
      if (type == CatalogAnnouncementType.episode &&
          (seriesId == null || seriesId.isEmpty)) {
        debugPrint('cotas episode notification has no series id');
        return;
      }
      final section = switch (type) {
        CatalogAnnouncementType.movie => CatalogSection.vod,
        CatalogAnnouncementType.series ||
        CatalogAnnouncementType.episode => CatalogSection.series,
      };
      final itemId = type == CatalogAnnouncementType.episode
          ? seriesId!
          : contentId;
      final rawTitle = pending['title'];
      final itemName = rawTitle is String && rawTitle.trim().isNotEmpty
          ? rawTitle
          : switch (type) {
              CatalogAnnouncementType.movie => UiText.catalogNewMovieFallback,
              CatalogAnnouncementType.series => UiText.catalogNewSeriesFallback,
              CatalogAnnouncementType.episode =>
                UiText.catalogNewSeriesFallback,
            };
      navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ContentDetailPage(
            item: CatalogItem(id: itemId, name: itemName, section: section),
            catalog: widget.dependencies.catalogRepository,
            playback: widget.dependencies.playbackController,
            progress: widget.dependencies.progressController,
            preferences: widget.dependencies.preferencesController,
            downloads: widget.dependencies.downloadController,
            accountUserId: widget.dependencies.sessionController.profile?.id,
            initialEpisodeId: type == CatalogAnnouncementType.episode
                ? contentId
                : null,
            initialSeasonNumber: pending['seasonNumber'] is int
                ? pending['seasonNumber'] as int
                : null,
            initialEpisodeNumber: pending['episodeNumber'] is int
                ? pending['episodeNumber'] as int
                : null,
            onContentUnavailable: () {
              final announcementId = pending['announcementId'];
              if (announcementId is String && announcementId.isNotEmpty) {
                unawaited(
                  widget.dependencies.inboxController.markCatalogUnavailable(
                    announcementId,
                  ),
                );
              }
            },
          ),
        ),
      );
    });
  }

  void _onIntroFinished() {
    if (!mounted) {
      return;
    }
    StartupClock.mark('intro-finished');
    setState(() {
      _introActive = false;
      _introFinished = true;
    });
  }

  @override
  void dispose() {
    _catalogPollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.dependencies.sessionController.removeListener(_onSession);
    widget.dependencies.devicesController.removeListener(_onDevicesNotice);
    widget.dependencies.connectionController.removeListener(
      _onConnectionChanged,
    );
    widget.dependencies.iptvController.removeListener(_onIptvChanged);
    widget.dependencies.devicesController.stopWatching();
    widget.dependencies.connectionController.dispose();
    widget.dependencies.sessionController.dispose();
    widget.dependencies.catalogController.dispose();
    widget.dependencies.playbackController.dispose();
    widget.dependencies.onboardingController.dispose();
    widget.dependencies.preferencesController.dispose();
    widget.dependencies.progressController.dispose();
    widget.dependencies.scheduleController.dispose();
    widget.dependencies.supportController.dispose();
    widget.dependencies.inboxController.dispose();
    widget.dependencies.devicesController.dispose();
    widget.dependencies.iptvController.dispose();
    widget.dependencies.xtreamCatalogController.dispose();
    widget.dependencies.xtreamPlaybackController.dispose();
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.dependencies.sessionController;
    final onboarding = widget.dependencies.onboardingController;
    final preferences = widget.dependencies.preferencesController;
    final performance = widget.dependencies.performance;
    return ListenableBuilder(
      listenable: Listenable.merge([preferences, performance]),
      builder: (context, _) {
        UiText.applyLanguage(preferences.preferences.language);
        final visual = performance.config;
        const overlay = SystemUiOverlayStyle(
          statusBarColor: Colors.black,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Colors.black,
          systemNavigationBarIconBrightness: Brightness.light,
          systemNavigationBarDividerColor: Colors.black,
          systemNavigationBarContrastEnforced: false,
        );
        return MaterialApp(
          navigatorKey: _navKey,
          title: UiText.appName,
          theme: adaptPerformanceTheme(
            CotasTheme.light().copyWith(
              appBarTheme: const AppBarTheme(systemOverlayStyle: overlay),
            ),
            visual,
          ),
          darkTheme: adaptPerformanceTheme(
            CotasTheme.dark().copyWith(
              appBarTheme: const AppBarTheme(systemOverlayStyle: overlay),
            ),
            visual,
          ),
          themeMode: ThemeMode.dark,
          locale: preferences.preferences.locale,
          supportedLocales: const [Locale('es'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            return PerformanceScope(
              manager: performance,
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: overlay,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          home: AccountScope(
            preferences: preferences,
            progress: widget.dependencies.progressController,
            schedule: widget.dependencies.scheduleController,
            support: widget.dependencies.supportController,
            child: ListenableBuilder(
              listenable: Listenable.merge([session, onboarding]),
              builder: (context, _) {
                final booting =
                    !onboarding.ready ||
                    !preferences.ready ||
                    !_sessionBootstrapped ||
                    session.phase == SessionPhase.restoring;

                final authenticated =
                    session.phase == SessionPhase.authenticated &&
                    session.profile != null;
                final readyForShell = !booting;

                Widget shell;
                if (!readyForShell) {
                  // Negro puro: sin spinner. El video cubre mientras arranca.
                  shell = const ColoredBox(
                    color: Colors.black,
                    child: SizedBox.expand(),
                  );
                } else if (authenticated) {
                  shell = ServiceShell(
                    key: ValueKey('service-${session.profile!.id}'),
                    dependencies: widget.dependencies,
                  );
                } else {
                  shell = CotasAccountLoginPage(
                    dependencies: widget.dependencies,
                  );
                }

                final showIntro = _introActive && !_introFinished;
                if (!showIntro && _introFinished) {
                  return shell;
                }

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Colors.black),
                    // Destino debajo del intro (misma ranura siempre, con Key estable).
                    if (readyForShell)
                      KeyedSubtree(
                        key: const ValueKey('post-intro-shell'),
                        child: shell,
                      ),
                    if (showIntro)
                      Positioned.fill(
                        key: const ValueKey('intro-layer'),
                        child: BrandIntroOverlay(
                          key: _introKey,
                          shellReady: _shellReady.future,
                          onFinished: _onIntroFinished,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class CotasConfigErrorApp extends StatelessWidget {
  const CotasConfigErrorApp({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: UiText.appName,
      theme: CotasTheme.dark(),
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  UiText.appName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Text(UiText.serviceUnavailable),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
