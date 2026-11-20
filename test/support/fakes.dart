import 'dart:convert';

import 'package:appcotasiptv/app/app_dependencies.dart';
import 'package:appcotasiptv/core/config/app_config.dart';
import 'package:appcotasiptv/core/logging/safe_logger.dart';
import 'package:appcotasiptv/core/network/network_probe.dart';
import 'package:appcotasiptv/core/performance/connectivity_performance_service.dart';
import 'package:appcotasiptv/core/performance/device_capability_service.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/core/network/api_client.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/downloads/data/download_store.dart';
import 'package:appcotasiptv/features/onboarding/data/onboarding_store.dart';
import 'package:appcotasiptv/features/onboarding/domain/external_actions.dart';
import 'package:appcotasiptv/features/session/application/google_identity_client.dart';
import 'package:http/http.dart' as http;

import 'memory_inbox_store.dart';
import 'memory_prefs_stores.dart';
import 'memory_session_store.dart';

export 'memory_inbox_store.dart';
export 'memory_prefs_stores.dart';
export 'memory_session_store.dart';

AppConfig testConfig() {
  return AppConfig.resolve(
    environmentName: 'development',
    apiBaseUrl: 'http://127.0.0.1:3100',
  );
}

AppDependencies testDependencies({
  required http.Client client,
  SessionStore? store,
  OnboardingStore? onboardingStore,
  ExternalActions? externalActions,
  DateTime Function()? now,
  SafeLogger? logger,
  bool onboardingCompleted = true,
  GoogleIdentityClient? googleIdentity,
}) {
  return AppDependencies.assemble(
    config: testConfig(),
    httpClient: client,
    store: store ?? MemorySessionStore(),
    onboardingStore:
        onboardingStore ??
        MemoryOnboardingStore(completed: onboardingCompleted),
    externalActions: externalActions ?? RecordingExternalActions(),
    preferencesStore: MemoryPreferencesStore(),
    progressStore: MemoryProgressStore(),
    remindersStore: MemoryRemindersStore(),
    inboxStore: MemoryInboxStore(),
    now: now ?? () => DateTime.utc(2026, 10, 22, 12),
    logger: logger ?? SafeLogger(enabled: false),
    googleIdentity: googleIdentity,
    downloadStore: MemoryDownloadStore(),
    performance: PerformanceManager(
      source: const FixedCapabilitySource(DeviceSnapshot.unknown),
      store: MemoryPerformancePreferenceStore(),
      connectivity: ConnectivityPerformanceService(
        probe: const FixedNetworkProbe(true),
      ),
      enableMonitor: false,
    ),
    dispose: () {},
  );
}

http.Response jsonResponse(
  Object? body,
  int status, {
  Map<String, String>? headers,
}) {
  return http.Response(
    body is String ? body : jsonEncode(body),
    status,
    headers: {'content-type': 'application/json', ...?headers},
  );
}

const demoCorrelation = '11111111-1111-4111-8111-111111111111';

Map<String, Object> authenticatedBody({
  String accessToken = 'access-token',
  String refreshToken = 'refresh-token',
}) {
  return {
    'type': 'authenticated',
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresIn': 120,
    'tokenType': 'Bearer',
  };
}

Map<String, Object> profileBody() {
  return {
    'id': demoCorrelation,
    'username': 'linea.demo',
    'role': 'CUSTOMER',
    'mfaEnabled': false,
  };
}

ApiClient testApiClient({
  required http.Client client,
  required SessionStore store,
  DateTime Function()? now,
  SafeLogger? logger,
}) {
  return ApiClient(
    config: testConfig(),
    httpClient: client,
    logger: logger ?? SafeLogger(enabled: false),
    readAccessToken: () async => (await store.read())?.accessToken,
    correlationIdFactory: () => demoCorrelation,
  );
}

Map<String, Object?> catalogPageBody({
  required List<Map<String, Object?>> items,
  int page = 1,
  int limit = 40,
  int? total,
}) {
  return {
    'page': page,
    'limit': limit,
    'total': total ?? items.length,
    'totalPages': 1,
    'items': items,
  };
}
