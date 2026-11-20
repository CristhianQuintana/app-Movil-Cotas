import 'package:appcotasiptv/app/cotas_app.dart';
import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:appcotasiptv/features/onboarding/domain/onboarding_validation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';
import 'support/sync_client.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('validación de cuenta', () {
    test('exige términos y campos obligatorios', () {
      final errors = validateAccountForm(
        username: '',
        password: '',
        termsAccepted: false,
      );
      expect(errors.username, isNotNull);
      expect(errors.password, isNotNull);
      expect(errors.terms, isNotNull);
      expect(errors.hasErrors, isTrue);
    });
  });

  testWidgets('el primer arranque abre el login de cuenta, no la bienvenida', (
    tester,
  ) async {
    await _prepareSurface(tester);
    final dependencies = testDependencies(
      onboardingCompleted: false,
      client: SyncClient((request) {
        if (request.url.path == ApiPaths.ready) {
          return jsonResponse({
            'status': 'ok',
            'checks': {'database': 'up'},
          }, 200);
        }
        return jsonResponse({'status': 'ok'}, 200);
      }),
    );
    await tester.pumpWidget(CotasApp(dependencies: dependencies, showOnboardingIntro: false));
    await _until(tester, find.byKey(const Key('cotas-login-email')));
    expect(find.byKey(const Key('cotas-login-google')), findsOneWidget);
    expect(find.textContaining('sin límites'), findsNothing);
    expect(find.byKey(const Key('iptv-method-xtream')), findsNothing);
  });

  testWidgets('el login de cuenta no avanza con el correo vacío', (
    tester,
  ) async {
    await _prepareSurface(tester);
    final dependencies = testDependencies(
      onboardingCompleted: false,
      client: SyncClient((_) => jsonResponse({'status': 'ok'}, 200)),
    );
    await tester.pumpWidget(CotasApp(dependencies: dependencies, showOnboardingIntro: false));
    await _until(tester, find.byKey(const Key('cotas-login-submit')));
    await tester.ensureVisible(find.byKey(const Key('cotas-login-submit')));
    await tester.tap(find.byKey(const Key('cotas-login-submit')));
    await tester.pump();
    expect(find.byKey(const Key('cotas-login-error')), findsOneWidget);
    expect(find.byKey(const Key('iptv-empty-home')), findsNothing);
  });

  testWidgets('el correo válido abre el home sin catálogo IPTV', (
    tester,
  ) async {
    await _prepareSurface(tester);
    final dependencies = testDependencies(
      onboardingCompleted: false,
      client: SyncClient((request) {
        final path = request.url.path;
        switch (path) {
          case ApiPaths.live:
            return jsonResponse({'status': 'ok'}, 200);
          case ApiPaths.ready:
            return jsonResponse({
              'status': 'ok',
              'checks': {'database': 'up'},
            }, 200);
          case ApiPaths.login:
            return jsonResponse(authenticatedBody(), 200);
          case ApiPaths.me:
            return jsonResponse(profileBody(), 200);
          case ApiPaths.liveCategories:
          case ApiPaths.vodCategories:
          case ApiPaths.seriesCategories:
            return jsonResponse(
              catalogPageBody(
                items: [
                  {'id': '8', 'name': 'Comedia', 'parentId': null},
                ],
              ),
              200,
            );
          case ApiPaths.liveStreams:
          case ApiPaths.vodStreams:
          case ApiPaths.series:
            return jsonResponse(catalogPageBody(items: const []), 200);
          default:
            return jsonResponse({'code': 'NOT_FOUND'}, 404);
        }
      }),
    );

    await tester.pumpWidget(CotasApp(dependencies: dependencies, showOnboardingIntro: false));
    await _until(tester, find.byKey(const Key('cotas-login-email')));
    await tester.enterText(
      find.byKey(const Key('cotas-login-email')),
      'cliente@cotasperu.com',
    );
    await tester.enterText(
      find.byKey(const Key('cotas-login-password')),
      'clave-secreta',
    );
    await tester.ensureVisible(find.byKey(const Key('cotas-login-submit')));
    await tester.tap(find.byKey(const Key('cotas-login-submit')));
    await _until(tester, find.byKey(const Key('iptv-method-xtream')));
    expect(find.byKey(const Key('catalog-home')), findsNothing);
    expect(find.text('¡Todo listo!'), findsNothing);
  });

  testWidgets(
    'sin sesión muestra el login aunque el onboarding estuviera marcado',
    (tester) async {
      await _prepareSurface(tester);
      final dependencies = testDependencies(
        onboardingCompleted: true,
        client: SyncClient((request) {
          if (request.url.path == ApiPaths.ready) {
            return jsonResponse({
              'status': 'ok',
              'checks': {'database': 'up'},
            }, 200);
          }
          return jsonResponse({'status': 'ok'}, 200);
        }),
      );
      await tester.pumpWidget(CotasApp(dependencies: dependencies, showOnboardingIntro: false));
      await _until(tester, find.byKey(const Key('cotas-login-email')));
      expect(find.textContaining('sin límites'), findsNothing);
    },
  );

  testWidgets('credenciales inválidas permanecen en el login de cuenta', (
    tester,
  ) async {
    await _prepareSurface(tester);
    final dependencies = testDependencies(
      onboardingCompleted: false,
      client: SyncClient((request) {
        if (request.url.path == ApiPaths.login) {
          return jsonResponse({
            'statusCode': 401,
            'code': 'UNAUTHORIZED',
            'message': 'invalid',
            'correlationId': demoCorrelation,
          }, 401);
        }
        if (request.url.path == ApiPaths.ready) {
          return jsonResponse({
            'status': 'ok',
            'checks': {'database': 'up'},
          }, 200);
        }
        return jsonResponse({'status': 'ok'}, 200);
      }),
    );
    await tester.pumpWidget(CotasApp(dependencies: dependencies, showOnboardingIntro: false));
    await _until(tester, find.byKey(const Key('cotas-login-email')));
    await tester.enterText(
      find.byKey(const Key('cotas-login-email')),
      'cliente@cotasperu.com',
    );
    await tester.enterText(
      find.byKey(const Key('cotas-login-password')),
      'mala',
    );
    await tester.ensureVisible(find.byKey(const Key('cotas-login-submit')));
    await tester.tap(find.byKey(const Key('cotas-login-submit')));
    await _until(tester, find.byKey(const Key('cotas-login-error')));
    expect(find.byKey(const Key('iptv-empty-home')), findsNothing);
  });
}

Future<void> _prepareSurface(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 80; attempt++) {
    await tester.pump(const Duration(milliseconds: 50));
    try {
      if (finder.evaluate().isNotEmpty) {
        return;
      }
    } on Object {
      // El árbol puede estar a mitad de transición; se reintenta.
    }
  }
  final visible = tester.allWidgets
      .whereType<Text>()
      .map((text) => text.data)
      .join(' | ');
  fail('No apareció $finder. Textos: $visible');
}
