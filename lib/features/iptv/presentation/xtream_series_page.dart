import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/iptv/application/xtream_catalog_controller.dart';
import 'package:appcotasiptv/features/iptv/data/xtream_client.dart';
import 'package:appcotasiptv/features/iptv/domain/iptv_models.dart';
import 'package:appcotasiptv/features/playback/application/playback_controller.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';
import 'package:appcotasiptv/features/playback/presentation/player_page.dart';
import 'package:flutter/material.dart';

class XtreamSeriesPage extends StatefulWidget {
  const XtreamSeriesPage({
    super.key,
    required this.entry,
    required this.catalog,
    required this.playback,
  });

  final XtreamEntry entry;
  final XtreamCatalogController catalog;
  final PlaybackController playback;

  @override
  State<XtreamSeriesPage> createState() => _XtreamSeriesPageState();
}

class _XtreamSeriesPageState extends State<XtreamSeriesPage> {
  XtreamSeriesDetail? _detail;
  Object? _error;
  bool _loading = true;
  int? _season;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await widget.catalog.series(widget.entry.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _detail = detail;
        _loading = false;
        _season = detail == null || detail.episodes.isEmpty
            ? null
            : detail.episodes.first.seasonNumber;
      });
    } on XtreamRejectedException {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'No se pudo validar el usuario o la contraseña.';
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = 'El servidor no está disponible. Inténtalo nuevamente.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final episodes = detail?.episodes
            .where((episode) => _season == null || episode.seasonNumber == _season)
            .toList() ??
        const <XtreamEpisode>[];
    final seasons = <int>[];
    if (detail != null) {
      for (final episode in detail.episodes) {
        if (!seasons.contains(episode.seasonNumber)) {
          seasons.add(episode.seasonNumber);
        }
      }
      seasons.sort();
    }
    return Scaffold(
      backgroundColor: CotasColors.background,
      appBar: AppBar(title: Text(widget.entry.name)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$_error', textAlign: TextAlign.center),
                  TextButton(onPressed: _load, child: Text(UiText.iptvRetry)),
                ],
              ),
            )
          : episodes.isEmpty
          ? Center(child: Text(UiText.iptvEmptySection))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if ((detail?.plot ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(detail!.plot!),
                  ),
                if (seasons.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DropdownButton<int>(
                      value: _season,
                      isExpanded: true,
                      items: [
                        for (final season in seasons)
                          DropdownMenuItem(value: season, child: Text('T$season')),
                      ],
                      onChanged: (value) => setState(() => _season = value),
                    ),
                  ),
                for (final episode in episodes)
                  ListTile(
                    title: Text(episode.name),
                    subtitle: Text('T${episode.seasonNumber} E${episode.episodeNumber ?? ''}'),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlayerPage(
                            controller: widget.playback,
                            request: PlaybackRequest(
                              contentType: PlaybackContentType.series,
                              streamId: episode.id,
                              title: episode.name,
                              seriesId: widget.entry.id,
                              seasonNumber: episode.seasonNumber,
                              containerExtension: episode.containerExtension,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
    );
  }
}
