import 'dart:async';

import 'package:appcotasiptv/app/cotas_theme.dart';
import 'package:appcotasiptv/core/performance/performance_manager.dart';
import 'package:appcotasiptv/core/network/network_probe.dart';
import 'package:appcotasiptv/app/ui_text.dart';
import 'package:appcotasiptv/features/onboarding/domain/onboarding_constants.dart';
import 'package:appcotasiptv/features/playback/application/playback_controller.dart';
import 'package:appcotasiptv/features/playback/domain/playback_models.dart';
import 'package:appcotasiptv/features/progress/application/progress_controller.dart';
import 'package:appcotasiptv/features/progress/domain/playback_progress.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({
    super.key,
    required this.request,
    this.controller,
    this.progress,
    this.resumePositionMs,
    this.localPath,
    this.network,
  });

  final PlaybackController? controller;
  final PlaybackRequest request;
  final ProgressController? progress;
  final int? resumePositionMs;

  /// Archivo local ya descargado. No vuelve a pedir autorización al servidor.
  final String? localPath;
  final NetworkProbe? network;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> with WidgetsBindingObserver {
  static const _controlsHideDelay = Duration(seconds: 3);

  Player? _player;
  VideoController? _videoController;
  StreamSubscription<String>? _errorSub;
  StreamSubscription<bool>? _playingSub;
  String? _localError;
  bool _authorizing = true;
  bool _released = false;
  bool _ready = false;
  bool _fullscreen = false;
  bool _controlsVisible = true;
  Timer? _progressTimer;
  Timer? _hideControlsTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  bool get _showsMaintenanceArt {
    final error = _localError?.toLowerCase() ?? '';
    return _localError == UiText.channelMaintenance ||
        error.contains('mantenimiento') ||
        error.contains('maintenance');
  }

  Future<void> _start() async {
    final local = widget.localPath;
    if (local != null && local.isNotEmpty) {
      await _attach(
        PlaybackAuthorization(
          contentType: PlaybackContentType.vod,
          streamId: widget.request.streamId,
          title: widget.request.title,
          delivery: 'local',
          protocolHint: 'progressive',
          streamUrl: Uri.file(local),
          accessMaterialEmbedded: false,
        ),
        localFile: true,
      );
      return;
    }
    final online = await (widget.network ?? const DnsNetworkProbe()).isOnline;
    if (!mounted || _released) {
      return;
    }
    if (!online) {
      setState(() {
        _authorizing = false;
        _localError = UiText.offlineOnlineBlocked;
      });
      return;
    }
    final controller = widget.controller;
    if (controller == null) {
      setState(() {
        _authorizing = false;
        _localError = UiText.playbackRejected;
      });
      return;
    }
    final granted = await controller.authorize(widget.request);
    if (!mounted || _released) {
      return;
    }
    if (granted == null) {
      setState(() {
        _authorizing = false;
        _localError = controller.message ?? UiText.playbackRejected;
      });
      return;
    }
    await _attach(granted);
  }

  Future<void> _prepareAudioSession() async {
    final session = await AudioSession.instance;
    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.duckOthers,
        avAudioSessionMode: AVAudioSessionMode.moviePlayback,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.movie,
          usage: AndroidAudioUsage.media,
          flags: AndroidAudioFlags.none,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: true,
      ),
    );
    await session.setActive(true);
  }

  Future<void> _attach(
    PlaybackAuthorization granted, {
    bool localFile = false,
  }) async {
    debugPrint(
      'cotas playback open '
      'type=${granted.contentType.name} id=${granted.streamId} '
      'hint=${granted.protocolHint} scheme=${granted.streamUrl.scheme} '
      'host=${granted.streamUrl.host}',
    );
    final headers = localFile
        ? const <String, String>{}
        : await widget.controller!.playerHeaders(granted.streamUrl);
    if (!mounted || _released) {
      return;
    }
    try {
      await _prepareAudioSession();
    } catch (error) {
      debugPrint('cotas playback audio session failed: $error');
    }
    if (!mounted || _released) {
      return;
    }

    final tuning = PerformanceScope.playbackOf(context);
    MediaKit.ensureInitialized();
    final player = Player(
      configuration: PlayerConfiguration(
        title: 'COTAS TV',
        bufferSize: tuning.bufferBytes,
      ),
    );
    // media_kit ya elige hwdec auto-safe en Android. No se fuerza otra resolución:
    // Xtream y COTAS entregan una sola variante.
    final videoController = VideoController(
      player,
      configuration: const VideoControllerConfiguration(
        enableHardwareAcceleration: true,
      ),
    );
    _errorSub = player.stream.error.listen((message) {
      if (message.trim().isEmpty || !mounted || _released) {
        return;
      }
      debugPrint('cotas playback media_kit error: $message');
    });
    _playingSub = player.stream.playing.listen((playing) {
      if (!mounted || _released) {
        return;
      }
      if (playing) {
        _scheduleHideControls();
      }
    });

    try {
      await player.open(
        Media(granted.streamUrl.toString(), httpHeaders: headers),
        play: true,
      );
      await player.setVolume(100);
      await player.setAudioTrack(AudioTrack.auto());

      final resume = widget.resumePositionMs;
      if (resume != null &&
          resume > 5000 &&
          granted.contentType != PlaybackContentType.live) {
        await player.seek(Duration(milliseconds: resume));
      }

      if (!mounted || _released) {
        await player.dispose();
        return;
      }

      final tracks = player.state.tracks.audio;
      debugPrint(
        'cotas playback audio tracks=${tracks.length} '
        'volume=${player.state.volume} playing=${player.state.playing}',
      );

      setState(() {
        _player = player;
        _videoController = videoController;
        _authorizing = false;
        _ready = true;
        _localError = null;
        _controlsVisible = true;
      });
      _scheduleHideControls();
      _progressTimer?.cancel();
      _progressTimer = Timer.periodic(const Duration(seconds: 12), (_) {
        _persistProgress();
      });
    } catch (error, stack) {
      debugPrint(
        'cotas playback open failed '
        'type=${granted.contentType.name} id=${granted.streamId} '
        'hint=${granted.protocolHint} scheme=${granted.streamUrl.scheme} '
        'host=${granted.streamUrl.host} error=$error',
      );
      debugPrint('$stack');
      await _errorSub?.cancel();
      await _playingSub?.cancel();
      await player.dispose();
      if (!mounted || _released) {
        return;
      }
      final detail = '$error'.toLowerCase();
      final unreachable =
          detail.contains('sockettimeoutexception') ||
          detail.contains('failed to connect') ||
          detail.contains('connection refused') ||
          detail.contains('network is unreachable');
      final isLive = granted.contentType == PlaybackContentType.live;
      setState(() {
        _authorizing = false;
        _ready = false;
        _localError = unreachable
            ? UiText.playbackUnreachable
            : isLive
            ? UiText.channelMaintenance
            : UiText.playbackOpenFailed;
      });
      widget.controller?.clear();
    }
  }

  void _scheduleHideControls() {
    _hideControlsTimer?.cancel();
    if (!_controlsVisible) {
      return;
    }
    _hideControlsTimer = Timer(_controlsHideDelay, () {
      if (!mounted || _released || !_controlsVisible) {
        return;
      }
      final player = _player;
      if (player == null || !player.state.playing) {
        return;
      }
      setState(() => _controlsVisible = false);
    });
  }

  void _revealControls() {
    _hideControlsTimer?.cancel();
    if (!_controlsVisible) {
      setState(() => _controlsVisible = true);
    }
    _scheduleHideControls();
  }

  void _onPlayerTap() {
    if (_controlsVisible) {
      _hideControlsTimer?.cancel();
      setState(() => _controlsVisible = false);
      return;
    }
    _revealControls();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final player = _player;
    if (player == null) {
      return;
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      player.pause();
      return;
    }
    if (state == AppLifecycleState.resumed && !_released) {
      player.play();
      unawaited(
        AudioSession.instance.then((session) => session.setActive(true)),
      );
    }
  }

  Future<void> _enterFullscreen() async {
    _revealControls();
    setState(() => _fullscreen = true);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _exitFullscreen() async {
    _revealControls();
    setState(() => _fullscreen = false);
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: SystemUiOverlay.values,
    );
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _toggleFullscreen() async {
    if (_fullscreen) {
      await _exitFullscreen();
    } else {
      await _enterFullscreen();
    }
  }

  Future<void> _persistProgress() async {
    final progress = widget.progress;
    final player = _player;
    if (progress == null || player == null) {
      return;
    }
    final position = player.state.position.inMilliseconds;
    final duration = player.state.duration.inMilliseconds;
    if (duration <= 0) {
      return;
    }
    final request = widget.request;
    if (request.contentType == PlaybackContentType.vod) {
      await progress.savePosition(
        contentKey: PlaybackProgressEntry.keyForVod(request.streamId),
        contentType: 'vod',
        contentId: request.streamId,
        positionMs: position,
        durationMs: duration,
      );
      return;
    }
    final seriesId = request.seriesId;
    final season = request.seasonNumber;
    if (seriesId == null || season == null) {
      return;
    }
    await progress.savePosition(
      contentKey: PlaybackProgressEntry.keyForEpisode(
        seriesId: seriesId,
        seasonNumber: season,
        episodeId: request.streamId,
      ),
      contentType: 'episode',
      contentId: request.streamId,
      positionMs: position,
      durationMs: duration,
      seriesId: seriesId,
      seasonNumber: season,
      episodeId: request.streamId,
    );
  }

  Future<void> _release() async {
    _progressTimer?.cancel();
    _hideControlsTimer?.cancel();
    await _persistProgress();
    if (_released) {
      return;
    }
    _released = true;
    await _errorSub?.cancel();
    await _playingSub?.cancel();
    _errorSub = null;
    _playingSub = null;
    final player = _player;
    _player = null;
    _videoController = null;
    if (player != null) {
      try {
        await player.pause();
      } catch (_) {}
      await player.dispose();
    }
    widget.controller?.clear();
    try {
      final session = await AudioSession.instance;
      await session.setActive(false);
    } catch (_) {}
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: SystemUiOverlay.values,
    );
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _hideControlsTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (!_released) {
      _released = true;
      unawaited(_errorSub?.cancel());
      unawaited(_playingSub?.cancel());
      final player = _player;
      _player = null;
      _videoController = null;
      player?.dispose();
      widget.controller?.clear();
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.edgeToEdge,
        overlays: SystemUiOverlay.values,
      );
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
    super.dispose();
  }

  Widget _topBar(BuildContext context, {required bool fullscreen}) {
    return SafeArea(
      bottom: false,
      child: Row(
        children: [
          IconButton(
            key: const Key('player-close'),
            tooltip: UiText.playbackClose,
            color: Colors.white,
            onPressed: () async {
              await _release();
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
            icon: const Icon(Icons.close),
          ),
          Expanded(
            child: Text(
              widget.request.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (fullscreen)
            IconButton(
              key: const Key('player-exit-fullscreen'),
              tooltip: UiText.playbackExitFullscreen,
              color: Colors.white,
              onPressed: _exitFullscreen,
              icon: const Icon(Icons.fullscreen_exit),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    final videoController = _videoController;
    final playing = !_authorizing && _localError == null && _ready &&
        player != null &&
        videoController != null;

    if (!playing) {
      return Scaffold(
        key: const Key('player-page'),
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: CotasColors.onSurface,
          title: Text(
            widget.request.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          leading: IconButton(
            key: const Key('player-close'),
            tooltip: UiText.playbackClose,
            icon: const Icon(Icons.close),
            onPressed: () async {
              await _release();
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
        body: SafeArea(
          child: Center(
            child: _authorizing
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        key: Key('player-loading'),
                      ),
                      const SizedBox(height: 16),
                      Text(UiText.playbackAuthorizing),
                    ],
                  )
                : _localError != null
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_showsMaintenanceArt) ...[
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 420,
                              maxHeight: 420,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.asset(
                                OnboardingAssets.channelMaintenance,
                                key: const Key('player-maintenance-image'),
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        Text(
                          _localError!,
                          key: const Key('player-error'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _showsMaintenanceArt
                                ? CotasColors.onSurface
                                : CotasColors.error,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () async {
                            await _release();
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          child: Text(UiText.playbackClose),
                        ),
                      ],
                    ),
                  )
                : Text(UiText.playbackOpenFailed),
          ),
        ),
      );
    }

    return Scaffold(
      key: const Key('player-page'),
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onPlayerTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: Colors.black,
              child: Center(
                child: _fullscreen
                    ? Video(
                        controller: videoController,
                        controls: NoVideoControls,
                        fill: Colors.black,
                      )
                    : AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Video(
                          controller: videoController,
                          controls: NoVideoControls,
                          fill: Colors.black,
                        ),
                      ),
              ),
            ),
            if (_controlsVisible) ...[
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ColoredBox(
                  color: Colors.black54,
                  child: _topBar(context, fullscreen: _fullscreen),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: _Controls(
                    player: player,
                    fullscreen: _fullscreen,
                    onToggleFullscreen: _toggleFullscreen,
                    onUserInteraction: _revealControls,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.player,
    required this.fullscreen,
    required this.onToggleFullscreen,
    required this.onUserInteraction,
  });

  final Player player;
  final bool fullscreen;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onUserInteraction;

  Future<void> _seekBy(Duration offset) async {
    final duration = player.state.duration;
    var target = player.state.position + offset;
    if (target < Duration.zero) {
      target = Duration.zero;
    }
    if (duration > Duration.zero && target > duration) {
      target = duration;
    }
    await player.seek(target);
  }

  Future<void> _replayFromStart() async {
    await player.seek(Duration.zero);
    await player.play();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: player.stream.playing,
      initialData: player.state.playing,
      builder: (context, playingSnap) {
        final isPlaying = playingSnap.data ?? false;
        return ColoredBox(
          color: Colors.black45,
          child: Row(
            children: [
              IconButton(
                key: const Key('player-replay'),
                tooltip: UiText.playbackReplay,
                onPressed: () {
                  onUserInteraction();
                  _replayFromStart();
                },
                icon: const Icon(Icons.replay, color: Colors.white),
              ),
              IconButton(
                key: const Key('player-rewind-10'),
                tooltip: UiText.playbackRewind10,
                onPressed: () {
                  onUserInteraction();
                  _seekBy(const Duration(seconds: -10));
                },
                icon: const Icon(Icons.replay_10, color: Colors.white),
              ),
              IconButton(
                key: const Key('player-toggle'),
                tooltip: isPlaying
                    ? UiText.playbackPause
                    : UiText.playbackPlay,
                onPressed: () {
                  onUserInteraction();
                  if (isPlaying) {
                    player.pause();
                  } else {
                    player.play();
                  }
                },
                icon: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.white,
                ),
              ),
              IconButton(
                key: const Key('player-forward-10'),
                tooltip: UiText.playbackForward10,
                onPressed: () {
                  onUserInteraction();
                  _seekBy(const Duration(seconds: 10));
                },
                icon: const Icon(Icons.forward_10, color: Colors.white),
              ),
              Expanded(
                child: StreamBuilder<Duration>(
                  stream: player.stream.position,
                  initialData: player.state.position,
                  builder: (context, positionSnap) {
                    final position = positionSnap.data ?? Duration.zero;
                    final duration = player.state.duration;
                    final maxMs = duration.inMilliseconds;
                    final value = maxMs <= 0
                        ? 0.0
                        : (position.inMilliseconds / maxMs).clamp(0.0, 1.0);
                    return SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 12,
                        ),
                        activeTrackColor: CotasColors.secondary,
                        inactiveTrackColor: CotasColors.outline,
                        thumbColor: CotasColors.secondary,
                      ),
                      child: Slider(
                        value: value,
                        onChangeStart: (_) => onUserInteraction(),
                        onChanged: maxMs <= 0
                            ? null
                            : (v) {
                                onUserInteraction();
                                player.seek(
                                  Duration(
                                    milliseconds: (v * maxMs).round(),
                                  ),
                                );
                              },
                      ),
                    );
                  },
                ),
              ),
              IconButton(
                key: const Key('player-fullscreen'),
                tooltip: fullscreen
                    ? UiText.playbackExitFullscreen
                    : UiText.playbackFullscreen,
                onPressed: () {
                  onUserInteraction();
                  onToggleFullscreen();
                },
                icon: Icon(
                  fullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
