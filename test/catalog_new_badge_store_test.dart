import 'package:appcotasiptv/features/catalog/data/catalog_new_badge_store.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('primera siembra no marca NUEVO', () async {
    final store = CatalogNewBadgeStore();
    await store.syncVisibleIds(const ['a', 'b']);
    expect(store.isNew('a'), isFalse);
    expect(store.isNew('b'), isFalse);
  });

  test('una ID observada por primera vez no se considera nueva', () async {
    final store = CatalogNewBadgeStore();
    await store.syncVisibleIds(const ['a']);
    await store.syncVisibleIds(const ['a', 'nuevo']);
    expect(store.isNew('a'), isFalse);
    expect(store.isNew('nuevo'), isFalse);
  });

  test('anuncio del backend activa la ventana', () async {
    final store = CatalogNewBadgeStore();
    final now = DateTime.now().toUtc();
    await store.applyAnnouncementTimes({
      'film-1': now.subtract(const Duration(hours: 2)),
      'film-old': now.subtract(const Duration(hours: 30)),
    });
    expect(store.isNew('film-1', now: now), isTrue);
    expect(store.isNew('film-old', now: now), isFalse);
    expect(
      store.isNew(
        'future-film',
        addedAt: now.add(const Duration(minutes: 1)),
        now: now,
      ),
      isFalse,
    );
  });

  test('solo películas pueden mostrar la marca NUEVO', () async {
    final now = DateTime.utc(2026, 11, 13, 12);
    final store = CatalogNewBadgeStore();
    await store.applyAnnouncementTimes({'film-1': now});
    final addedAt = now.subtract(const Duration(hours: 1));

    expect(
      store.isNewItem(
        CatalogItem(
          id: 'film-1',
          name: 'Película',
          section: CatalogSection.vod,
          addedAt: addedAt,
        ),
        now: now,
      ),
      isTrue,
    );
    for (final section in [CatalogSection.series, CatalogSection.live]) {
      expect(
        store.isNewItem(
          CatalogItem(
            id: 'film-1',
            name: 'Otro tipo',
            section: section,
            addedAt: addedAt,
          ),
          now: now,
        ),
        isFalse,
      );
    }
  });

  test('la vigencia del anuncio vence y se conserva al recargar', () async {
    final now = DateTime.utc(2026, 11, 13, 12);
    final store = CatalogNewBadgeStore();
    await store.syncVisibleIds(const ['existing']);
    await store.applyAnnouncementTimes({
      'new-movie': now.subtract(const Duration(hours: 23)),
    });

    final reloaded = CatalogNewBadgeStore();
    await reloaded.ensureLoaded();
    expect(reloaded.isNew('new-movie', now: now), isTrue);
    expect(
      reloaded.isNew('new-movie', now: now.add(const Duration(hours: 2))),
      isFalse,
    );
    expect(reloaded.isNew('existing', now: now), isFalse);
  });
}
