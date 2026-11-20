import 'dart:convert';

import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Conserva la línea base observada y las fechas de anuncios del catálogo.
final class CatalogNewBadgeStore {
  CatalogNewBadgeStore({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  static const _key = 'cotas.catalog.new_badge.v2';
  static const window = Duration(hours: 24);

  final Set<String> _catalogIds = {};
  final Map<String, DateTime> _announcedAt = {};
  bool _seeded = false;
  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) {
      return;
    }
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) {
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return;
      }
      if (decoded['seeded'] == true) {
        _seeded = true;
      }
      final idsRaw = decoded['catalogIds'];
      if (idsRaw is List) {
        _catalogIds.addAll(
          idsRaw.map((id) => '$id'.trim()).where((id) => id.isNotEmpty),
        );
      }
      final announcementsRaw = decoded['announcedAt'];
      if (announcementsRaw is Map) {
        for (final entry in announcementsRaw.entries) {
          final at = DateTime.tryParse('${entry.value}')?.toUtc();
          if (at == null) {
            continue;
          }
          _announcedAt['${entry.key}'] = at;
        }
      }
    } on Object {
      // Best-effort.
    }
  }

  /// Registra IDs observados; su primera aparición no los considera nuevos.
  Future<void> syncVisibleIds(Iterable<String> ids) async {
    await ensureLoaded();
    final keys = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    final wasSeeded = _seeded;
    var changed = false;
    for (final id in keys) {
      changed = _catalogIds.add(id) || changed;
    }
    if (!_seeded) {
      _seeded = true;
    }
    if (changed || !wasSeeded) {
      await _persist();
    }
  }

  /// Conserva fechas explícitas de incorporación reportadas por anuncios.
  Future<void> applyAnnouncementTimes(
    Map<String, DateTime> contentCreatedAt,
  ) async {
    await ensureLoaded();
    if (contentCreatedAt.isEmpty) {
      return;
    }
    var changed = false;
    for (final entry in contentCreatedAt.entries) {
      final id = entry.key.trim();
      if (id.isEmpty) {
        continue;
      }
      final at = entry.value.toUtc();
      final previous = _announcedAt[id];
      if (previous == null || at.isAfter(previous)) {
        _announcedAt[id] = at;
        changed = true;
      }
    }
    if (changed) {
      await _persist();
    }
  }

  bool isNew(String id, {DateTime? addedAt, DateTime? now}) =>
      _isRecent(_announcedAt[id.trim()], now) || _isRecent(addedAt, now);

  bool isNewItem(CatalogItem item, {DateTime? now}) =>
      item.section == CatalogSection.vod &&
      isNew(item.id, addedAt: item.addedAt, now: now);

  bool _isRecent(DateTime? at, DateTime? now) {
    if (at == null) {
      return false;
    }
    final clock = (now ?? _now()).toUtc();
    final age = clock.difference(at.toUtc());
    return !age.isNegative && age <= window;
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'seeded': _seeded,
          'catalogIds': _catalogIds.toList(growable: false),
          'announcedAt': {
            for (final entry in _announcedAt.entries)
              entry.key: entry.value.toUtc().toIso8601String(),
          },
        }),
      );
    } on Object {
      // Ignorar.
    }
  }
}
