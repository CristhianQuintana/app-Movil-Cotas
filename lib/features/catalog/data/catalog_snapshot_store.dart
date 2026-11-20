import 'dart:convert';

import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Caché local del Home para pintar al instante en el siguiente arranque.
final class CatalogSnapshotStore {
  CatalogSnapshotStore();

  static const _key = 'cotas.catalog.home.snapshot.v1';

  Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } on Object {
      return null;
    }
  }

  Future<HomeFeed?> readHome() async {
    try {
      final prefs = await _prefs();
      if (prefs == null) {
        return null;
      }
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) {
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      return _homeFromJson(Map<String, Object?>.from(decoded));
    } on Object {
      return null;
    }
  }

  Future<void> writeHome(HomeFeed feed) async {
    if (feed.isEmpty) {
      return;
    }
    try {
      final prefs = await _prefs();
      if (prefs == null) {
        return;
      }
      await prefs.setString(_key, jsonEncode(_homeToJson(feed)));
    } on Object {
      // Caché best-effort.
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await _prefs();
      await prefs?.remove(_key);
    } on Object {
      // Ignorar.
    }
  }

  Map<String, Object?> _homeToJson(HomeFeed feed) => {
    'heroes': feed.heroes.map(_itemToJson).toList(),
    'rails': feed.rails.map(_railToJson).toList(),
  };

  HomeFeed? _homeFromJson(Map<String, Object?> json) {
    final heroesRaw = json['heroes'];
    final railsRaw = json['rails'];
    if (heroesRaw is! List || railsRaw is! List) {
      return null;
    }
    final heroes = <CatalogItem>[];
    for (final entry in heroesRaw) {
      final item = _itemFromJson(entry);
      if (item != null) {
        heroes.add(item);
      }
    }
    final rails = <HomeRail>[];
    for (final entry in railsRaw) {
      final rail = _railFromJson(entry);
      if (rail != null) {
        rails.add(rail);
      }
    }
    return HomeFeed(heroes: heroes, rails: rails);
  }

  Map<String, Object?> _itemToJson(CatalogItem item) => {
    'id': item.id,
    'name': item.name,
    'section': item.section.name,
    'categoryId': item.categoryId,
    'imageUrl': item.imageUrl,
    'rating': item.rating,
    'year': item.year,
    'addedAt': item.addedAt?.toUtc().toIso8601String(),
    'isNew': item.isNew,
  };

  CatalogItem? _itemFromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final map = Map<String, Object?>.from(raw);
    final id = '${map['id'] ?? ''}'.trim();
    final name = '${map['name'] ?? ''}'.trim();
    final sectionName = '${map['section'] ?? ''}';
    if (id.isEmpty || name.isEmpty) {
      return null;
    }
    final section = CatalogSection.values.firstWhere(
      (value) => value.name == sectionName,
      orElse: () => CatalogSection.vod,
    );
    final addedAt = DateTime.tryParse('${map['addedAt'] ?? ''}')?.toUtc();
    final isNewRaw = map['isNew'];
    final isNew = isNewRaw == true ||
        (isNewRaw is String && isNewRaw.toLowerCase() == 'true');
    return CatalogItem(
      id: id,
      name: name,
      section: section,
      categoryId: map['categoryId'] as String?,
      imageUrl: map['imageUrl'] as String?,
      rating: map['rating'] as String?,
      year: map['year'] as String?,
      addedAt: addedAt,
      isNew: isNew,
    );
  }

  Map<String, Object?> _railToJson(HomeRail rail) => {
    'id': rail.id,
    'title': rail.title,
    'section': rail.section.name,
    'items': rail.items.map(_itemToJson).toList(),
  };

  HomeRail? _railFromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final map = Map<String, Object?>.from(raw);
    final id = '${map['id'] ?? ''}'.trim();
    final title = '${map['title'] ?? ''}'.trim();
    final sectionName = '${map['section'] ?? ''}';
    final itemsRaw = map['items'];
    if (id.isEmpty || title.isEmpty || itemsRaw is! List) {
      return null;
    }
    final section = CatalogSection.values.firstWhere(
      (value) => value.name == sectionName,
      orElse: () => CatalogSection.vod,
    );
    final items = <CatalogItem>[];
    for (final entry in itemsRaw) {
      final item = _itemFromJson(entry);
      if (item != null) {
        items.add(item);
      }
    }
    if (items.isEmpty) {
      return null;
    }
    return HomeRail(
      id: id,
      title: title,
      section: section,
      items: items,
    );
  }
}
