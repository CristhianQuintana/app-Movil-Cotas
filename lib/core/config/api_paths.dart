/// Rutas del cliente móvil. Las nuevas (§2–6) siguen el prefijo /api/v1.
abstract final class ApiPaths {
  static const live = '/api/v1/health/live';
  static const ready = '/api/v1/health/ready';
  static const login = '/api/v1/auth/login';
  static const register = '/api/v1/auth/register';
  static const google = '/api/v1/auth/google';
  static const googleLink = '/api/v1/auth/google/link';
  static const refresh = '/api/v1/auth/refresh';
  static const logout = '/api/v1/auth/logout';
  static const me = '/api/v1/auth/me';

  static const liveCategories = '/api/v1/catalog/live/categories';
  static const liveStreams = '/api/v1/catalog/live/streams';
  static String liveStreamEpg(String streamId) =>
      '/api/v1/catalog/live/streams/$streamId/epg';
  static const liveEpgBatch = '/api/v1/catalog/live/epg';
  /// Búsqueda global de programas (modo Programas en Canales).
  static const liveEpgSearch = '/api/v1/catalog/live/epg/search';
  static const vodCategories = '/api/v1/catalog/vod/categories';
  static const vodStreams = '/api/v1/catalog/vod/streams';
  static String vodStream(String streamId) =>
      '/api/v1/catalog/vod/streams/$streamId';
  static const seriesCategories = '/api/v1/catalog/series/categories';
  static const series = '/api/v1/catalog/series';
  static String seriesDetails(String seriesId) =>
      '/api/v1/catalog/series/$seriesId';
  static String seriesSeasons(String seriesId) =>
      '/api/v1/catalog/series/$seriesId/seasons';
  static String seriesEpisodes(String seriesId, int seasonNumber) =>
      '/api/v1/catalog/series/$seriesId/seasons/$seasonNumber/episodes';

  static const playbackAuthorizations = '/api/v1/playback/authorizations';

  /// Preferencias de cuenta (tema/idioma sincronizados + notificaciones + playback).
  static const preferences = '/api/v1/account/preferences';

  /// Suscripción / línea IPTV (snapshot XUI en PostgreSQL).
  static const accountSubscription = '/api/v1/account/subscription';

  /// Progreso de reproducción (continuar viendo / episodios).
  static const playbackProgress = '/api/v1/account/playback-progress';
  static String playbackProgressItem(String contentKey) =>
      '/api/v1/account/playback-progress/$contentKey';

  /// Recordatorios EPG.
  static const reminders = '/api/v1/account/reminders';
  static String reminder(String id) => '/api/v1/account/reminders/$id';

  /// Soporte: config remota, FAQ y reportes.
  static const supportConfig = '/api/v1/support/config';
  static const supportFaq = '/api/v1/support/faq';
  static const supportReports = '/api/v1/support/reports';

  /// Token FCM del dispositivo de sesión actual.
  static const pushToken = '/api/v1/devices/push-token';

  /// Sesiones/dispositivos de la cuenta (`used`/`limit` + items).
  static const devices = '/api/v1/devices';
  static String device(String id) => '/api/v1/devices/$id';

  /// Vincular TV por código QR (`linkCode`).
  static const deviceLinkApprove = '/api/v1/auth/device-link/approve';

  /// Legacy (mantener por compatibilidad en builds antiguos).
  static const pushDevices = '/api/v1/notifications/devices';

  /// Historial de novedades de catálogo.
  static const catalogAnnouncements = '/api/v1/catalog/announcements';
}
