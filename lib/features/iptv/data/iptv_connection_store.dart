import 'dart:convert';

import 'package:appcotasiptv/core/security/cotas_secure_storage.dart';
import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/session/data/line_session_port.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class IptvConnectionStore {
  Future<StoredIptvLink?> read(String accountUserId);

  Future<void> write(StoredIptvLink link);

  Future<void> clear(String accountUserId);

  /// `null` cuando esa cuenta todavía no tiene directorio de servidores.
  Future<List<SavedXtreamServer>?> readXtreams(String accountUserId);

  Future<void> writeXtreams(String accountUserId, List<SavedXtreamServer> servers);
}

final class MemoryIptvConnectionStore implements IptvConnectionStore {
  final Map<String, StoredIptvLink> values = {};
  final Map<String, List<SavedXtreamServer>> xtreams = {};

  @override
  Future<void> clear(String accountUserId) async {
    values.remove(accountUserId);
  }

  @override
  Future<StoredIptvLink?> read(String accountUserId) async {
    return values[accountUserId];
  }

  @override
  Future<void> write(StoredIptvLink link) async {
    values[link.accountUserId] = link;
  }

  @override
  Future<List<SavedXtreamServer>?> readXtreams(String accountUserId) async {
    final saved = xtreams[accountUserId];
    return saved == null ? null : List.of(saved);
  }

  @override
  Future<void> writeXtreams(
    String accountUserId,
    List<SavedXtreamServer> servers,
  ) async {
    xtreams[accountUserId] = List.of(servers);
  }
}

/// Credenciales y tokens de línea en el Keystore, separados por cuenta COTAS.
final class SecureIptvConnectionStore implements IptvConnectionStore {
  SecureIptvConnectionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? CotasSecureStorage.instance;

  final FlutterSecureStorage _storage;
  static final _accountId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  @override
  Future<void> clear(String accountUserId) async {
    if (!_accountId.hasMatch(accountUserId)) {
      return;
    }
    await _storage.delete(key: _key(accountUserId));
  }

  @override
  Future<StoredIptvLink?> read(String accountUserId) async {
    if (!_accountId.hasMatch(accountUserId)) {
      return null;
    }
    try {
      final raw = await _storage.read(key: _key(accountUserId));
      if (raw == null || raw.isEmpty) {
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      return _fromJson(accountUserId, decoded);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(StoredIptvLink link) async {
    if (!_accountId.hasMatch(link.accountUserId)) {
      throw ArgumentError('La cuenta no puede asociarse a una conexión.');
    }
    await _storage.write(
      key: _key(link.accountUserId),
      value: jsonEncode(_toJson(link)),
    );
  }

  @override
  Future<List<SavedXtreamServer>?> readXtreams(String accountUserId) async {
    if (!_accountId.hasMatch(accountUserId)) {
      return const [];
    }
    try {
      final raw = await _storage.read(key: _xtreamKey(accountUserId));
      if (raw == null || raw.isEmpty) {
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const [];
      }
      return decoded.map(_xtreamFromJson).whereType<SavedXtreamServer>().toList();
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> writeXtreams(
    String accountUserId,
    List<SavedXtreamServer> servers,
  ) async {
    if (!_accountId.hasMatch(accountUserId)) {
      throw ArgumentError('La cuenta no puede asociarse a una conexión.');
    }
    await _storage.write(
      key: _xtreamKey(accountUserId),
      value: jsonEncode(servers.map(_xtreamToJson).toList()),
    );
  }

  String _key(String accountUserId) => 'cotas.iptv.link.$accountUserId';

  String _xtreamKey(String accountUserId) => 'cotas.iptv.xtreams.$accountUserId';

  Map<String, String> _xtreamToJson(SavedXtreamServer server) {
    return {
      'id': server.id,
      'displayName': server.displayName,
      'serverUrl': server.serverUrl,
      'username': server.username,
      'password': server.password,
    };
  }

  SavedXtreamServer? _xtreamFromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final serverUrl = _string(raw['serverUrl']);
    final username = _string(raw['username']);
    final password = _string(raw['password']);
    if (serverUrl == null || username == null || password == null) {
      return null;
    }
    final id = _string(raw['id']) ?? xtreamServerId(serverUrl, username);
    return SavedXtreamServer(
      id: id,
      displayName: _string(raw['displayName']) ?? '',
      serverUrl: serverUrl,
      username: username,
      password: password,
    );
  }

  Map<String, Object?> _toJson(StoredIptvLink link) {
    return {
      'mode': link.mode.name,
      'serverUrl': link.serverUrl,
      'username': link.username,
      'password': link.password,
      'accessToken': link.accessToken,
      'refreshToken': link.refreshToken,
      'accessExpiresAt': link.accessExpiresAt?.toUtc().toIso8601String(),
    };
  }

  StoredIptvLink? _fromJson(String accountUserId, Map<dynamic, dynamic> json) {
    final mode = switch (json['mode']) {
      'cotas' => IptvServiceMode.cotas,
      'xtream' => IptvServiceMode.xtream,
      _ => null,
    };
    if (mode == null) {
      return null;
    }
    final link = StoredIptvLink(
      accountUserId: accountUserId,
      mode: mode,
      serverUrl: _string(json['serverUrl']),
      username: _string(json['username']),
      password: _string(json['password']),
      accessToken: _string(json['accessToken']),
      refreshToken: _string(json['refreshToken']),
      accessExpiresAt: DateTime.tryParse(
        _string(json['accessExpiresAt']) ?? '',
      )?.toUtc(),
    );
    if (mode == IptvServiceMode.cotas && link.lineSession == null) {
      return null;
    }
    if (mode == IptvServiceMode.xtream &&
        (link.serverUri == null ||
            link.username == null ||
            link.password == null)) {
      return null;
    }
    return link;
  }

  String? _string(Object? value) {
    if (value is! String) {
      return null;
    }
    final text = value.trim();
    return text.isEmpty ? null : text;
  }
}

/// Adapta el almacén de la línea al puerto que usa la sesión de cuenta.
final class StoredLineSession implements LineSessionPort {
  StoredLineSession(this.store);

  final IptvConnectionStore store;

  @override
  bool active = false;

  @override
  String? accountUserId;

  @override
  Future<void> clear() async {
    final id = accountUserId;
    active = false;
    if (id != null) {
      await store.clear(id);
    }
  }

  @override
  Future<StoredSession?> read() async {
    final id = accountUserId;
    if (id == null) {
      return null;
    }
    return (await store.read(id))?.lineSession;
  }

  @override
  Future<void> writeSession(StoredSession session) async {
    final id = accountUserId;
    if (id == null) {
      return;
    }
    final current = await store.read(id);
    if (current == null || current.mode != IptvServiceMode.cotas) {
      return;
    }
    await store.write(current.copyWithSession(session));
  }
}
