import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:appcotasiptv/core/logging/safe_logger.dart';
import 'package:appcotasiptv/core/network/network_probe.dart';
import 'package:appcotasiptv/core/performance/connectivity_performance_service.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/core/network/media_url_rewrite.dart';
import 'package:appcotasiptv/core/security/secure_session_store.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/account/application/devices_controller.dart';
import 'package:appcotasiptv/features/account/data/account_api.dart';
import 'package:appcotasiptv/features/catalog/application/catalog_controller.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_api.dart';
import 'package:appcotasiptv/features/catalog/data/catalog_repository.dart';
import 'package:appcotasiptv/features/downloads/application/download_controller.dart';
import 'package:appcotasiptv/features/downloads/data/download_store.dart';
import 'package:appcotasiptv/features/downloads/data/native_download_bridge.dart';
import 'package:appcotasiptv/features/connection/application/connection_controller.dart';
import 'package:appcotasiptv/features/connection/data/health_api.dart';
import 'package:appcotasiptv/features/iptv/application/iptv_connection_controller.dart';
import 'package:appcotasiptv/features/iptv/application/xtream_catalog_controller.dart';
import 'package:appcotasiptv/features/iptv/data/iptv_connection_store.dart';
import 'package:appcotasiptv/features/iptv/data/xtream_client.dart';
import 'package:appcotasiptv/features/iptv/data/xtream_playback_source.dart';
import 'package:appcotasiptv/features/session/application/google_identity_client.dart';
import 'package:appcotasiptv/features/session/data/google_sign_in_client.dart';
import 'package:appcotasiptv/features/notifications/application/inbox_controller.dart';
import 'package:appcotasiptv/features/notifications/application/catalog_announcement_sync.dart';
import 'package:appcotasiptv/features/notifications/data/catalog_announcement_store.dart';
import 'package:appcotasiptv/features/notifications/data/inbox_store.dart';
import 'package:appcotasiptv/features/notifications/local_notification_service.dart';
import 'package:appcotasiptv/features/notifications/push_device_api.dart';
import 'package:appcotasiptv/features/onboarding/application/onboarding_controller.dart';
import 'package:appcotasiptv/features/onboarding/data/onboarding_store.dart';
import 'package:appcotasiptv/features/onboarding/domain/external_actions.dart';
import 'package:appcotasiptv/features/playback/application/playback_controller.dart';
import 'package:appcotasiptv/features/playback/data/playback_api.dart';
import 'package:appcotasiptv/features/playback/data/playback_repository.dart';
import 'package:appcotasiptv/features/preferences/application/preferences_controller.dart';
import 'package:appcotasiptv/features/preferences/data/preferences_api.dart';
import 'package:appcotasiptv/features/preferences/data/preferences_store.dart';
import 'package:appcotasiptv/features/progress/application/progress_controller.dart';
import 'package:appcotasiptv/features/progress/data/progress_api.dart';
import 'package:appcotasiptv/features/progress/data/progress_store.dart';
import 'package:appcotasiptv/features/schedule/application/schedule_controller.dart';
import 'package:appcotasiptv/features/schedule/data/reminders_store.dart';
import 'package:appcotasiptv/features/schedule/data/schedule_api.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:appcotasiptv/features/support/application/support_controller.dart';
import 'package:appcotasiptv/features/support/data/support_api.dart';
import 'package:http/http.dart' as http;

final class AppDependencies {
  AppDependencies({
    required this.config,
    required this.connectionController,
    required this.sessionController,
    required this.catalogRepository,
    required this.catalogController,
    required this.playbackController,
    required this.onboardingController,
    required this.onboardingStore,
    required this.preferencesController,
    required this.progressController,
    required this.scheduleController,
    required this.supportController,
    required this.inboxController,
    required this.catalogAnnouncementSync,
    required this.devicesController,
    required this.notifications,
    required this.pushDeviceApi,
    required this.iptvController,
    required this.xtreamCatalogController,
    required this.xtreamPlaybackController,
    required this.googleIdentity,
    required this.downloadController,
    required this.performance,
    required this.dispose,
  });

  final AppConfig config;
  final ConnectionController connectionController;
  final SessionController sessionController;
  final CatalogRepository catalogRepository;
  final CatalogController catalogController;
  final PlaybackController playbackController;
  final OnboardingController onboardingController;
  final OnboardingStore onboardingStore;
  final PreferencesController preferencesController;
  final ProgressController progressController;
  final ScheduleController scheduleController;
  final SupportController supportController;
  final InboxController inboxController;
  final CatalogAnnouncementSync catalogAnnouncementSync;
  final DevicesController devicesController;
  final LocalNotificationService notifications;
  final PushDeviceApi pushDeviceApi;
  final IptvConnectionController iptvController;
  final XtreamCatalogController xtreamCatalogController;
  final PlaybackController xtreamPlaybackController;
  final GoogleIdentityClient googleIdentity;
  final DownloadController downloadController;
  final PerformanceManager performance;
  final void Function() dispose;

  factory AppDependencies.production(AppConfig config) {
    final client = http.Client();
    final store = SecureSessionStore();
    final onboardingStore = SecureOnboardingStore();
    final clock = DateTime.now;
    final google = config.googleServerClientId.isEmpty
        ? const DisabledGoogleIdentity()
        : GoogleSignInIdentityClient(config.googleServerClientId);
    return AppDependencies.assemble(
      config: config,
      httpClient: client,
      store: store,
      onboardingStore: onboardingStore,
      deviceIds: SecureDeviceIdStore(),
      iptvStore: SecureIptvConnectionStore(),
      googleIdentity: google,
      now: clock,
      logger: SafeLogger(),
      dispose: client.close,
    );
  }

  factory AppDependencies.assemble({
    required AppConfig config,
    required http.Client httpClient,
    required SessionStore store,
    required OnboardingStore onboardingStore,
    required DateTime Function() now,
    required SafeLogger logger,
    required void Function() dispose,
    ExternalActions? externalActions,
    PreferencesStore? preferencesStore,
    ProgressStore? progressStore,
    RemindersStore? remindersStore,
    InboxStore? inboxStore,
    LocalNotificationService? notifications,
    DeviceIdStore? deviceIds,
    IptvConnectionStore? iptvStore,
    GoogleIdentityClient? googleIdentity,
    DownloadStore? downloadStore,
    PerformanceManager? performance,
  }) {
    // Reescritura LAN de iconos solo en desarrollo; en público no aplica.
    MediaUrlRewrite.enabled = config.environment == AppEnvironment.development;
    final links = iptvStore ?? MemoryIptvConnectionStore();
    final line = StoredLineSession(links);
    late final AuthRepository auth;
    final apiClient = ApiClient(
      config: config,
      httpClient: httpClient,
      logger: logger,
      readAccessToken: () => auth.currentAccessToken(),
      // Catálogo live puede traer muchas filas + URLs de iconos.
      maxResponseBytes: 8 * 1024 * 1024,
    );
    final authApi = AuthApi(apiClient, now: now);
    final accountApi = AccountApi(apiClient);
    auth = AuthRepository(
      api: authApi,
      store: store,
      deviceIds:
          deviceIds ??
          const FixedDeviceIdStore('11111111-1111-4111-8111-111111111111'),
      accountApi: accountApi,
      line: line,
      now: now,
    );
    final xtream = XtreamClient(httpClient);
    final iptv = IptvConnectionController(
      auth: auth,
      store: links,
      line: line,
      xtream: xtream,
    );
    final catalog = CatalogRepository(api: CatalogApi(apiClient), auth: auth);
    final playback = PlaybackRepository(
      api: PlaybackApi(apiClient),
      auth: auth,
      isDemoLine: () => iptv.isDemoLine,
      demoStreams: xtream,
    );
    final session = SessionController(auth);
    final onboarding = OnboardingController(
      store: onboardingStore,
      session: session,
      externalActions: externalActions ?? UrlLauncherActions(),
      now: now,
    );
    final localNotifications = notifications ?? LocalNotificationService();
    final preferences = PreferencesController(
      store: preferencesStore ?? SharedPreferencesStore(),
      api: PreferencesApi(apiClient),
    );
    final progress = ProgressController(
      store: progressStore ?? SharedProgressStore(),
      api: ProgressApi(apiClient),
    );
    final inbox = InboxController(inboxStore ?? SharedInboxStore());
    final catalogAnnouncementSync = CatalogAnnouncementSync(
      fetchPage: ({String? since, String? cursor}) =>
          catalog.announcementPage(since: since, cursor: cursor),
      store: CatalogAnnouncementStore(),
      inbox: inbox,
      notifications: localNotifications,
      readPreferences: () => preferences.preferences,
    );
    final schedule = ScheduleController(
      api: ScheduleApi(apiClient),
      store: remindersStore ?? SharedRemindersStore(),
      notifications: localNotifications,
      onRemindersChanged: inbox.syncReminders,
    );
    final support = SupportController(SupportApi(apiClient));
    final devices = DevicesController(api: accountApi, session: session);
    final downloads = DownloadController(
      store: downloadStore,
      native: NativeDownloadBridge.supported ? NativeDownloadBridge() : null,
    );
    final performanceManager =
        performance ??
        PerformanceManager(
          connectivity: ConnectivityPerformanceService(
            probe: const DnsNetworkProbe(),
          ),
        );
    return AppDependencies(
      config: config,
      connectionController: ConnectionController(HealthApi(apiClient)),
      sessionController: session,
      catalogRepository: catalog,
      catalogController: CatalogController(
        catalog,
        now: now,
        prefetchBudget: performanceManager.adaptPrefetch,
      ),
      playbackController: PlaybackController(playback),
      onboardingController: onboarding,
      onboardingStore: onboardingStore,
      preferencesController: preferences,
      progressController: progress,
      scheduleController: schedule,
      supportController: support,
      inboxController: inbox,
      catalogAnnouncementSync: catalogAnnouncementSync,
      devicesController: devices,
      notifications: localNotifications,
      pushDeviceApi: PushDeviceApi(apiClient),
      iptvController: iptv,
      xtreamCatalogController: XtreamCatalogController(
        xtream: xtream,
        readCredentials: () => iptv.credentials,
      ),
      xtreamPlaybackController: PlaybackController(
        XtreamPlaybackSource(
          client: xtream,
          readCredentials: () => iptv.credentials,
        ),
      ),
      googleIdentity: googleIdentity ?? const DisabledGoogleIdentity(),
      downloadController: downloads,
      performance: performanceManager,
      dispose: () {
        performanceManager.dispose();
        downloads.dispose();
        dispose();
      },
    );
  }
}
