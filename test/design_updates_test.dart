import 'dart:async';
import 'dart:convert';

import 'package:appcotasiptv/app/cotas_app.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/core/device/device_id_store.dart';
import 'package:appcotasiptv/core/network/network_probe.dart';
import 'package:appcotasiptv/features/downloads/application/download_controller.dart';
import 'package:appcotasiptv/features/downloads/data/download_store.dart';
import 'package:appcotasiptv/features/downloads/data/native_download_bridge.dart';
import 'package:appcotasiptv/features/downloads/domain/download_models.dart';
import 'package:appcotasiptv/features/downloads/presentation/downloads_page.dart';
import 'package:appcotasiptv/features/iptv/application/iptv_connection_controller.dart';
import 'package:appcotasiptv/features/iptv/data/iptv_connection_store.dart';
import 'package:appcotasiptv/features/iptv/data/xtream_client.dart';
import 'package:appcotasiptv/features/iptv/presentation/iptv_connect_pages.dart';
import 'package:appcotasiptv/features/session/application/session_controller.dart';
import 'package:appcotasiptv/features/session/data/auth_api.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/sync_client.dart';

void main() {
  test('el registro usa el contrato COTAS y guarda la sesión', () async {
    final store = MemorySessionStore();
    final requests = <http.Request>[];
    final client = testApiClient(
      store: store,
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == ApiPaths.register) {
          return jsonResponse(authenticatedBody(accessToken: 'nueva-cuenta'), 200);
        }
        if (request.url.path == ApiPaths.me) {
          return jsonResponse(profileBody(), 200);
        }
        return jsonResponse({'code': 'NOT_FOUND'}, 404);
      }),
    );
    final session = SessionController(
      AuthRepository(
        api: AuthApi(client, now: () => DateTime.utc(2026, 11, 18)),
        store: store,
        deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
        now: () => DateTime.utc(2026, 11, 18),
      ),
    );

    await session.registerAccount(
      displayName: 'Ana',
      email: 'ana@cotasperu.com',
      password: 'clave-segura-12',
    );

    expect(session.phase, SessionPhase.authenticated);
    final body = jsonDecode(requests.first.body) as Map<String, dynamic>;
    expect(requests.first.url.path, ApiPaths.register);
    expect(body['email'], 'ana@cotasperu.com');
    expect(body['displayName'], 'Ana');
    expect(body['platform'], 'android');
    expect(body['deviceId'], 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
    expect(store.values['access'], 'nueva-cuenta');
    expect(store.values.values.join(' '), isNot(contains('clave-segura-12')));
  });

  test('una película progresiva se guarda y otra cuenta no la ve', () async {
    final store = MemoryDownloadStore();
    final downloads = DownloadController(
      store: store,
      network: const FixedNetworkProbe(true),
      client: MockClient((request) async {
        expect(request.url.toString(), contains('panel-secret'));
        return http.Response(
          'movie-bytes',
          200,
          headers: {'content-type': 'video/mp4'},
        );
      }),
    );

    final ok = await downloads.start(
      accountUserId: 'cuenta-a',
      mode: 'xtream',
      contentId: 'movie-1',
      title: 'Película',
      extension: 'mp4',
      resolve: () async => DownloadTarget(
        uri: Uri.parse('https://panel.example/movie/user/panel-secret/movie-1.mp4'),
        extension: 'mp4',
      ),
    );

    expect(ok, isTrue);
    expect(store.files.values.single, utf8.encode('movie-bytes'));
    expect(jsonEncode(downloads.records.map((item) => item.toJson()).toList()), isNot(contains('panel-secret')));
    expect(
      downloads.visible(accountUserId: 'cuenta-a', mode: 'xtream'),
      hasLength(1),
    );
    expect(
      downloads.visible(accountUserId: 'cuenta-b', mode: 'xtream'),
      isEmpty,
    );

    await downloads.delete(downloads.records.single);
    expect(store.files, isEmpty);
    expect(downloads.records, isEmpty);
    downloads.dispose();
  });

  test('un manifiesto HLS no se guarda como película', () async {
    final downloads = DownloadController(
      store: MemoryDownloadStore(),
      network: const FixedNetworkProbe(true),
      client: MockClient(
        (_) async => http.Response('#EXTM3U\n#EXTINF:1,\n', 200),
      ),
    );

    final ok = await downloads.start(
      accountUserId: 'cuenta-a',
      mode: 'cotas',
      contentId: 'live-like',
      title: 'No descargable',
      extension: 'mp4',
      resolve: () async => DownloadTarget(
        uri: Uri.parse('https://cdn.example/movie.mp4'),
        extension: 'mp4',
      ),
    );

    expect(ok, isFalse);
    expect(downloads.message, UiText.downloadsNotAllowed);
    expect(downloads.records, isEmpty);
    downloads.dispose();
  });

  test('sin espacio no se conserva la descarga', () async {
    final store = MemoryDownloadStore()..free = 32;
    final downloads = DownloadController(
      store: store,
      network: const FixedNetworkProbe(true),
      client: MockClient((_) async => http.Response('0123456789', 200)),
    );

    final ok = await downloads.start(
      accountUserId: 'cuenta-a',
      mode: 'cotas',
      contentId: 'grande',
      title: 'Grande',
      extension: 'mkv',
      resolve: () async => DownloadTarget(
        uri: Uri.parse('https://cdn.example/grande.mkv'),
        extension: 'mkv',
      ),
    );

    expect(ok, isFalse);
    expect(downloads.message, UiText.downloadsNoSpace);
    expect(store.files, isEmpty);
    downloads.dispose();
  });

  test('cancelar una descarga en curso no deja archivo', () async {
    final gate = Completer<void>();
    final store = MemoryDownloadStore();
    final downloads = DownloadController(
      store: store,
      network: const FixedNetworkProbe(true),
      client: _HoldClient(gate),
    );
    final future = downloads.start(
      accountUserId: 'cuenta-a',
      mode: 'xtream',
      contentId: 'movie-2',
      title: 'En curso',
      extension: 'mp4',
      resolve: () async => DownloadTarget(
        uri: Uri.parse('https://cdn.example/movie-2.mp4'),
        extension: 'mp4',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    downloads.cancel(
      accountUserId: 'cuenta-a',
      mode: 'xtream',
      contentId: 'movie-2',
    );
    gate.complete();
    expect(await future, isFalse);
    expect(store.files, isEmpty);
    expect(downloads.visible(accountUserId: 'cuenta-a', mode: 'xtream'), isEmpty);
    downloads.dispose();
  });

  test('al reabrir se conserva la película lista y se descarta la interrumpida', () async {
    final store = MemoryDownloadStore()
      ..records = [
        const DownloadRecord(
          accountUserId: 'cuenta-a',
          mode: 'cotas',
          contentId: 'lista',
          title: 'Lista',
          relativePath: 'a/cotas/lista.mp4',
          bytes: 4,
          phase: DownloadPhase.completed,
        ),
        const DownloadRecord(
          accountUserId: 'cuenta-a',
          mode: 'cotas',
          contentId: 'cortada',
          title: 'Cortada',
          relativePath: 'a/cotas/cortada.mp4',
          bytes: 2,
          phase: DownloadPhase.running,
        ),
      ]
      ..files['a/cotas/lista.mp4'] = [1, 2, 3, 4]
      ..files['a/cotas/cortada.mp4'] = [9, 9];
    final downloads = DownloadController(
      store: store,
      network: const FixedNetworkProbe(false),
      client: MockClient((_) async => http.Response('', 500)),
    );

    await downloads.restore();

    expect(downloads.records.map((item) => item.contentId), ['lista']);
    expect(store.files.containsKey('a/cotas/cortada.mp4'), isFalse);
    expect(store.files.containsKey('a/cotas/lista.mp4'), isTrue);
    downloads.dispose();
  });

  testWidgets('la tarjeta STREAM CODE se expande y vuelve', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final iptv = IptvConnectionController(
      auth: AuthRepository(
        api: AuthApi(
          testApiClient(
            store: MemorySessionStore(),
            client: MockClient((_) async => http.Response('{}', 500)),
          ),
        ),
        store: MemorySessionStore(),
        deviceIds: const FixedDeviceIdStore('aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee'),
      ),
      store: MemoryIptvConnectionStore(),
      line: StoredLineSession(MemoryIptvConnectionStore()),
      xtream: XtreamClient(MockClient((_) async => http.Response('{}', 500))),
    );
    await tester.pumpWidget(MaterialApp(home: IptvMethodPage(iptv: iptv)));
    expect(find.text('STREAM CODE'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
    final top = tester.getRect(find.byKey(const Key('iptv-method-xtream')));
    final bottom = tester.getRect(find.byKey(const Key('iptv-method-cotas')));
    expect((top.height - bottom.height).abs(), lessThan(1));
    expect(top.width, bottom.width);

    await tester.tap(find.byKey(const Key('iptv-method-xtream')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('stream-manage-connections')), findsOneWidget);
    expect(find.byKey(const Key('stream-new-connection')), findsOneWidget);
    expect(find.byKey(const Key('xtream-server-url')), findsNothing);

    await tester.tap(find.byKey(const Key('stream-new-connection')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('xtream-server-url')), findsOneWidget);
    expect(find.byKey(const Key('cotas-line-username')), findsNothing);

    await tester.tap(find.byKey(const Key('iptv-access-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('xtream-server-url')), findsNothing);
    expect(find.byKey(const Key('stream-manage-connections')), findsOneWidget);

    await tester.tap(find.byKey(const Key('stream-manage-connections')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('stream-add-connection')), findsOneWidget);
    await tester.tap(find.byKey(const Key('stream-add-connection')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('xtream-server-url')), findsOneWidget);

    await tester.tap(find.byKey(const Key('iptv-access-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('stream-add-connection')), findsOneWidget);
    await tester.tap(find.byKey(const Key('iptv-access-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('xtream-server-url')), findsNothing);
    expect(find.text('LOGIN'), findsOneWidget);
  });

  testWidgets('el login muestra comenzar, Google y registrarme', (tester) async {
    final dependencies = testDependencies(
      client: SyncClient((_) => jsonResponse({'status': 'ok'}, 200)),
    );
    await tester.pumpWidget(
      CotasApp(dependencies: dependencies, showOnboardingIntro: false),
    );
    await _until(tester, find.byKey(const Key('cotas-login-email')));
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text(UiText.accountLoginTitle), findsOneWidget);
    expect(find.text(UiText.accountLoginSubmit), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.byKey(const Key('cotas-login-google')), findsOneWidget);
  });

  testWidgets('la tarjeta de descarga cabe en un teléfono', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const channel = MethodChannel('com.cotasperu.iptv/downloads');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'snapshot') {
        return [
          {
            'key': 'account|xtream|movie-1',
            'phase': 'running',
            'bytes': 108000000,
            'totalBytes': 1500000000,
          },
        ];
      }
      return null;
    });
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });
    final store = MemoryDownloadStore()
      ..records = [
        const DownloadRecord(
          accountUserId: 'account',
          mode: 'xtream',
          contentId: 'movie-1',
          title: 'Amenaza en lo profundo (2018)',
          relativePath: 'account/xtream/movie-1.mp4',
          bytes: 108000000,
          totalBytes: 1500000000,
          phase: DownloadPhase.running,
        ),
      ];
    final downloads = DownloadController(
      store: store,
      client: MockClient((_) async => http.Response('', 200)),
      native: NativeDownloadBridge(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DownloadsPage(
          downloads: downloads,
          accountUserId: 'account',
          mode: 'xtream',
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Pausar'), findsOneWidget);
    expect(find.text('Cancelar descarga'), findsOneWidget);
    expect(find.text('Eliminar'), findsOneWidget);
    expect(tester.takeException(), isNull);
    downloads.dispose();
  });
}

final class _HoldClient extends http.BaseClient {
  _HoldClient(this.gate);

  final Completer<void> gate;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    request.finalize();
    return http.StreamedResponse(
      Stream<List<int>>.fromFuture(() async {
        await gate.future;
        return <int>[1, 2, 3, 4];
      }()),
      200,
      contentLength: 4,
      headers: {'content-type': 'video/mp4'},
    );
  }
}

Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 60; attempt++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('No apareció $finder');
}
