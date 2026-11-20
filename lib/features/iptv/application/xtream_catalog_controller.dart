import 'package:appcotasiptv/features/iptv/data/xtream_client.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:flutter/foundation.dart';

final class XtreamSectionState {
  const XtreamSectionState({
    this.categories = const [],
    this.entries = const [],
    this.loading = false,
    this.message,
    this.categoryId,
  });

  final List<XtreamCategory> categories;
  final List<XtreamEntry> entries;
  final bool loading;
  final String? message;
  final String? categoryId;

  XtreamSectionState copyWith({
    List<XtreamCategory>? categories,
    List<XtreamEntry>? entries,
    bool? loading,
    String? message,
    String? categoryId,
    bool clearMessage = false,
    bool clearCategory = false,
  }) {
    return XtreamSectionState(
      categories: categories ?? this.categories,
      entries: entries ?? this.entries,
      loading: loading ?? this.loading,
      message: clearMessage ? null : message ?? this.message,
      categoryId: clearCategory ? null : categoryId ?? this.categoryId,
    );
  }
}

final class XtreamCatalogController extends ChangeNotifier {
  XtreamCatalogController({
    required this._xtream,
    required this._readCredentials,
  });

  final XtreamClient _xtream;
  final XtreamCredentials? Function() _readCredentials;
  final Map<XtreamKind, XtreamSectionState> _sections = {
    for (final kind in XtreamKind.values) kind: const XtreamSectionState(),
  };
  final Map<XtreamKind, int> _tickets = {
    for (final kind in XtreamKind.values) kind: 0,
  };

  XtreamSectionState stateFor(XtreamKind kind) => _sections[kind]!;

  Future<void> load(XtreamKind kind, {String? categoryId, bool force = false}) async {
    final current = _sections[kind]!;
    if (current.loading && !force) {
      return;
    }
    final credentials = _readCredentials();
    if (credentials == null) {
      _sections[kind] = current.copyWith(
        loading: false,
        message: 'No hay una conexión Xtream activa.',
        entries: const [],
      );
      notifyListeners();
      return;
    }
    final ticket = (_tickets[kind] ?? 0) + 1;
    _tickets[kind] = ticket;
    _sections[kind] = current.copyWith(
      loading: true,
      clearMessage: true,
      categoryId: categoryId,
      clearCategory: categoryId == null || categoryId.isEmpty,
    );
    notifyListeners();
    try {
      final categories = current.categories.isEmpty || force
          ? await _xtream.categories(credentials, kind)
          : current.categories;
      if (ticket != _tickets[kind]) {
        return;
      }
      final entries = await _xtream.entries(
        credentials,
        kind,
        categoryId: categoryId,
      );
      if (ticket != _tickets[kind]) {
        return;
      }
      _sections[kind] = XtreamSectionState(
        categories: categories,
        entries: entries,
        categoryId: categoryId,
        message: entries.isEmpty
            ? 'No se encontraron contenidos para esta sección.'
            : null,
      );
    } on XtreamRejectedException {
      if (ticket != _tickets[kind]) {
        return;
      }
      _sections[kind] = current.copyWith(
        loading: false,
        message: 'No se pudo validar el usuario o la contraseña.',
      );
    } on XtreamPayloadException {
      if (ticket != _tickets[kind]) {
        return;
      }
      _sections[kind] = current.copyWith(
        loading: false,
        categories: current.categories,
        message: 'No se pudo interpretar la respuesta del servidor.',
      );
    } on Object {
      if (ticket != _tickets[kind]) {
        return;
      }
      _sections[kind] = current.copyWith(
        loading: false,
        message: 'El servidor no está disponible. Inténtalo nuevamente.',
      );
    }
    notifyListeners();
  }

  Future<XtreamSeriesDetail?> series(String seriesId) async {
    final credentials = _readCredentials();
    if (credentials == null) {
      return null;
    }
    return _xtream.series(credentials, seriesId);
  }

  void reset() {
    for (final kind in XtreamKind.values) {
      _tickets[kind] = (_tickets[kind] ?? 0) + 1;
    }
    for (final kind in XtreamKind.values) {
      _sections[kind] = const XtreamSectionState();
    }
    notifyListeners();
  }
}
