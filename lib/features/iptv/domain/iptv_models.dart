import 'package:appcotasiptv/core/security/stored_session.dart';
import 'package:appcotasiptv/features/iptv/domain/xtream_url.dart';

enum IptvServiceMode { none, cotas, xtream }

enum IptvLinkPhase {
  notConnected,
  connecting,
  connected,
  unavailable,
  invalidCredentials,
  responseError,
}

enum XtreamKind { live, vod, series }

final class StoredIptvLink {
  const StoredIptvLink({
    required this.accountUserId,
    required this.mode,
    this.serverUrl,
    this.username,
    this.password,
    this.accessToken,
    this.refreshToken,
    this.accessExpiresAt,
  });

  final String accountUserId;
  final IptvServiceMode mode;
  final String? serverUrl;
  final String? username;
  final String? password;
  final String? accessToken;
  final String? refreshToken;
  final DateTime? accessExpiresAt;

  Uri? get serverUri {
    final raw = serverUrl;
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return normalizeXtreamServer(raw);
  }

  StoredSession? get lineSession {
    final access = accessToken;
    final refresh = refreshToken;
    final expiry = accessExpiresAt;
    if (mode != IptvServiceMode.cotas ||
        access == null ||
        access.isEmpty ||
        refresh == null ||
        refresh.isEmpty ||
        expiry == null) {
      return null;
    }
    return StoredSession(
      accessToken: access,
      refreshToken: refresh,
      accessExpiresAt: expiry,
      tokenType: 'Bearer',
    );
  }

  StoredIptvLink copyWithSession(StoredSession session) {
    return StoredIptvLink(
      accountUserId: accountUserId,
      mode: IptvServiceMode.cotas,
      username: username,
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      accessExpiresAt: session.accessExpiresAt,
    );
  }

  @override
  String toString() =>
      'StoredIptvLink(accountUserId: $accountUserId, mode: $mode)';
}

/// Servidor STREAM CODE guardado para una cuenta. La contraseña no se imprime.
final class SavedXtreamServer {
  const SavedXtreamServer({
    required this.id,
    required this.serverUrl,
    required this.username,
    required this.password,
    this.displayName = '',
  });

  final String id;
  final String serverUrl;
  final String username;
  final String password;
  final String displayName;

  String get title => displayName.trim().isEmpty ? host : displayName.trim();

  String get host {
    final uri = normalizeXtreamServer(serverUrl);
    if (uri == null) {
      return serverUrl;
    }
    if (uri.hasPort && uri.port != 80 && uri.port != 443) {
      return '${uri.host}:${uri.port}';
    }
    return uri.host;
  }

  @override
  String toString() => 'SavedXtreamServer(id: $id, host: $host)';
}

String xtreamServerId(String serverUrl, String username) {
  final raw = '${serverUrl.trim().toLowerCase()}|${username.trim().toLowerCase()}';
  var hash = 0x811c9dc5;
  for (final unit in raw.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16);
}

final class XtreamCredentials {
  const XtreamCredentials({
    required this.server,
    required this.username,
    required this.password,
  });

  final Uri server;
  final String username;
  final String password;

  @override
  String toString() => 'XtreamCredentials(host: ${server.host})';
}

final class XtreamEntry {
  const XtreamEntry({
    required this.id,
    required this.name,
    required this.kind,
    this.categoryId,
    this.imageUrl,
    this.backdropUrl,
    this.rating,
    this.containerExtension,
  });

  final String id;
  final String name;
  final XtreamKind kind;
  final String? categoryId;
  final String? imageUrl;
  final String? backdropUrl;
  final String? rating;
  final String? containerExtension;

  String? get posterUrl =>
      (imageUrl != null && imageUrl!.isNotEmpty) ? imageUrl : backdropUrl;

  String? get backgroundUrl =>
      (backdropUrl != null && backdropUrl!.isNotEmpty) ? backdropUrl : imageUrl;
}

final class XtreamCategory {
  const XtreamCategory({required this.id, required this.name});

  final String id;
  final String name;
}

final class XtreamEpisode {
  const XtreamEpisode({
    required this.id,
    required this.name,
    required this.seasonNumber,
    this.episodeNumber,
    this.containerExtension,
    this.imageUrl,
  });

  final String id;
  final String name;
  final int seasonNumber;
  final int? episodeNumber;
  final String? containerExtension;
  final String? imageUrl;
}

final class XtreamSeriesDetail {
  const XtreamSeriesDetail({
    required this.episodes,
    this.plot,
    this.coverUrl,
  });

  final List<XtreamEpisode> episodes;
  final String? plot;
  final String? coverUrl;
}

sealed class XtreamHandshake {
  const XtreamHandshake();
}

final class XtreamAccepted extends XtreamHandshake {
  const XtreamAccepted();
}

final class XtreamRejected extends XtreamHandshake {
  const XtreamRejected();
}

final class XtreamUnreachable extends XtreamHandshake {
  const XtreamUnreachable();
}

final class XtreamBadResponse extends XtreamHandshake {
  const XtreamBadResponse();
}
