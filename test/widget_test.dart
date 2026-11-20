import 'package:appcotasiptv/app/cotas_app.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/core/config/api_paths.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/fakes.dart';
import 'support/sync_client.dart';

void main() {
  testWidgets(
    'sin sesión muestra el login de la cuenta COTAS',
    (tester) async {
      final dependencies = testDependencies(
        client: SyncClient((request) {
          if (request.url.path == ApiPaths.ready) {
            return jsonResponse(
              {
                'status': 'ok',
                'checks': {'database': 'up'},
              },
              200,
              headers: {'x-correlation-id': demoCorrelation},
            );
          }
          return jsonResponse({'status': 'ok'}, 200);
        }),
      );
      await tester.pumpWidget(CotasApp(dependencies: dependencies, showOnboardingIntro: false));
      await _until(tester, find.byKey(const Key('cotas-login-email')));

      expect(find.byKey(const Key('cotas-login-google')), findsOneWidget);
      expect(find.byKey(const Key('onboarding-skip')), findsNothing);
      expect(find.byKey(const Key('iptv-method-xtream')), findsNothing);
      expect(find.text(UiText.databaseUp), findsNothing);
    },
  );

  testWidgets(
    'el login de cuenta se muestra aunque el health falle',
    (tester) async {
      final dependencies = testDependencies(
        client: SyncClient((request) {
          if (request.url.path == ApiPaths.live) {
            return jsonResponse({'status': 'ok'}, 200);
          }
          if (request.url.path == ApiPaths.ready) {
            return jsonResponse(
              {
                'statusCode': 503,
                'code': 'DEPENDENCY_UNAVAILABLE',
                'message': 'detalle interno que no debe verse',
                'correlationId': demoCorrelation,
              },
              503,
              headers: {'x-correlation-id': demoCorrelation},
            );
          }
          return jsonResponse({'status': 'ok'}, 200);
        }),
      );
      await tester.pumpWidget(CotasApp(dependencies: dependencies, showOnboardingIntro: false));
      await _until(tester, find.byKey(const Key('cotas-login-email')));

      expect(find.byKey(const Key('cotas-login-submit')), findsOneWidget);
      expect(find.text('detalle interno que no debe verse'), findsNothing);
    },
  );

  testWidgets(
    'la cuenta entra al home vacío y el cierre vuelve al login',
    (tester) async {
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
            case ApiPaths.logout:
              return http.Response('', 204);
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
              return jsonResponse(
                catalogPageBody(
                  items: [
                    {
                      'id': '3537',
                      'name': 'Canal Demo',
                      'categoryId': '8',
                      'iconUrl': null,
                      'epgChannelId': null,
                    },
                  ],
                ),
                200,
              );
            case ApiPaths.vodStreams:
              return jsonResponse(
                catalogPageBody(
                  items: [
                    {
                      'id': '456',
                      'name': 'Pelicula Demo',
                      'categoryId': '8',
                      'iconUrl': null,
                      'rating': '8',
                      'year': '2024',
                    },
                  ],
                ),
                200,
              );
            case ApiPaths.series:
              return jsonResponse(
                catalogPageBody(
                  items: [
                    {
                      'id': '97',
                      'name': 'Serie Demo',
                      'categoryId': '8',
                      'posterUrl': null,
                      'rating': '9',
                      'year': '2025',
                    },
                  ],
                ),
                200,
              );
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
      expect(find.byKey(const Key('iptv-method-page')), findsOneWidget);

      await tester.tap(find.byKey(const Key('account-menu')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('account-sheet')), findsOneWidget);
      expect(find.byKey(const Key('account-profile')), findsOneWidget);
      expect(find.byKey(const Key('account-link-tv')), findsNothing);
      expect(find.byKey(const Key('account-downloads')), findsNothing);
      expect(find.text('Comenzar'), findsNothing);
      expect(find.byKey(const Key('account-devices')), findsNothing);
      expect(find.byKey(const Key('account-settings')), findsOneWidget);
      expect(find.byKey(const Key('account-support')), findsOneWidget);
      await tester.tap(find.byKey(const Key('logout-button')));
      await tester.pumpAndSettle();
      expect(find.text(UiText.confirmSignOutTitle), findsOneWidget);
      await tester.tap(find.byKey(const Key('logout-confirm')));
      await _until(tester, find.byKey(const Key('cotas-login-email')));
      expect(find.byKey(const Key('iptv-empty-home')), findsNothing);
    },
  );

  testWidgets('una configuración inválida no arranca llamadas', (tester) async {
    await tester.pumpWidget(
      const CotasConfigErrorApp(
        message: 'Fuera de desarrollo la API debe usar HTTPS. No hay degradación a HTTP.',
      ),
    );

    expect(find.text(UiText.appName), findsOneWidget);
    // El cliente solo ve un mensaje genérico; sin hosts, puertos ni HTTPS.
    expect(find.text(UiText.serviceUnavailable), findsOneWidget);
    expect(find.textContaining('HTTPS'), findsNothing);
  });
}

Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 60; attempt++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  final visible = tester.allWidgets
      .whereType<Text>()
      .map((text) => text.data)
      .join(' | ');
  fail('No apareció $finder. Textos: $visible');
}
