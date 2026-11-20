import 'package:appcotasiptv/features/catalog/data/catalog_api.dart';
import 'package:appcotasiptv/features/catalog/domain/catalog_models.dart';
import 'package:appcotasiptv/features/session/data/auth_repository.dart';

final class CatalogRepository {
  CatalogRepository({required this.api, required this.auth});

  final CatalogApi api;
  final AuthRepository auth;

  Future<CatalogPage<CatalogCategory>> categories(
    CatalogSection section, {
    CatalogQuery query = const CatalogQuery(limit: 50),
  }) {
    return auth.withAuthorizedRetry(() {
      switch (section) {
        case CatalogSection.live:
          return api.liveCategories(query);
        case CatalogSection.vod:
          return api.vodCategories(query);
        case CatalogSection.series:
          return api.seriesCategories(query);
      }
    });
  }

  Future<CatalogPage<CatalogItem>> items(
    CatalogSection section, {
    required CatalogQuery query,
  }) {
    return auth.withAuthorizedRetry(() {
      switch (section) {
        case CatalogSection.live:
          return api.liveStreams(query);
        case CatalogSection.vod:
          return api.vodStreams(query);
        case CatalogSection.series:
          return api.series(query);
      }
    });
  }

  Future<ContentDetails> details(CatalogItem item) {
    return auth.withAuthorizedRetry(() {
      switch (item.section) {
        case CatalogSection.vod:
          return api.vodDetails(item.id);
        case CatalogSection.series:
          return api.seriesDetails(item.id);
        case CatalogSection.live:
          throw StateError('Los canales en vivo no tienen ficha de detalle.');
      }
    });
  }

  Future<ChannelEpgGuide> channelEpg(String streamId, {int limit = 24}) {
    return auth.withAuthorizedRetry(
      () => api.liveStreamEpg(streamId, limit: limit),
    );
  }

  Future<LiveEpgBatch> liveEpgBatch(List<String> streamIds, {int limit = 8}) {
    return auth.withAuthorizedRetry(
      () => api.liveEpgBatch(streamIds, limit: limit),
    );
  }

  Future<List<CatalogAnnouncement>> announcements({
    int page = 1,
    int limit = 40,
  }) {
    return auth.withAuthorizedRetry(
      () => api.fetchAnnouncements(page: page, limit: limit),
    );
  }

  Future<CatalogAnnouncementPage> announcementPage({
    String? since,
    String? cursor,
    int limit = 100,
  }) {
    return auth.withAuthorizedRetry(
      () =>
          api.fetchAnnouncementPage(since: since, cursor: cursor, limit: limit),
    );
  }
}
