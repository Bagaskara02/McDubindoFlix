import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../models/movie.dart';
import '../services/catalog_service.dart';
import '../services/user_storage_service.dart';
import '../theme/app_theme.dart';

class PlayerScreen extends StatefulWidget {
  final Movie initialMovie;
  final List<EpisodeItem> episodes;
  final int initialPositionSec;

  const PlayerScreen({
    super.key,
    required this.initialMovie,
    this.episodes = const [],
    this.initialPositionSec = 0,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late Movie _currentMovie;
  VideoPlayerController? _controller;
  Timer? _hideTimer;
  Timer? _saveTimer;

  bool _isResolving = true;
  bool _hasError = false;
  String _errorMessage = '';
  bool _showControls = true;
  bool _showEpisodeDrawer = false;
  double _playbackSpeed = 1.0;
  BoxFit _fitMode = BoxFit.contain;
  String? _seekBadge;
  Timer? _seekBadgeTimer;
  int _lastSavedSec = -1;

  int get _currentEpIndex {
    return widget.episodes.indexWhere(
      (e) =>
          (e.movie.id.isNotEmpty && e.movie.id == _currentMovie.id) ||
          (e.movie.slug.isNotEmpty && e.movie.slug == _currentMovie.slug),
    );
  }

  EpisodeItem? get _currentEp {
    final i = _currentEpIndex;
    return i >= 0 ? widget.episodes[i] : null;
  }

  bool get _hasPrevEp => widget.episodes.length > 1 && _currentEpIndex > 0;
  bool get _hasNextEp =>
      widget.episodes.length > 1 &&
      _currentEpIndex >= 0 &&
      _currentEpIndex < widget.episodes.length - 1;

  @override
  void initState() {
    super.initState();
    _currentMovie = widget.initialMovie;
    _enterLandscapeFullscreen();
    _loadStream(widget.initialMovie, seekSec: widget.initialPositionSec);
  }

  Future<void> _enterLandscapeFullscreen() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _restorePortrait() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _saveTimer?.cancel();
    _seekBadgeTimer?.cancel();
    _saveProgressNow();
    _controller?.dispose();
    _restorePortrait();
    super.dispose();
  }

  Future<void> _loadStream(Movie movie, {int seekSec = 0}) async {
    _saveProgressNow();
    _saveTimer?.cancel();
    _hideTimer?.cancel();
    final oldCtrl = _controller;
    _controller = null;

    setState(() {
      _currentMovie = movie;
      _isResolving = true;
      _hasError = false;
      _errorMessage = '';
      _showControls = true;
      _lastSavedSec = -1;
    });

    await oldCtrl?.dispose();

    final result = await CatalogService.instance.resolveStreamUrl(movie);
    if (!mounted) return;
    if (result == null || result.url.isEmpty) {
      setState(() {
        _isResolving = false;
        _hasError = true;
        _errorMessage = 'Tautan video tidak tersedia atau server sumber sedang sibuk.';
      });
      return;
    }

    try {
      final ctrl = VideoPlayerController.networkUrl(
        Uri.parse(result.url),
        httpHeaders: const {
          'Referer': 'https://www.dubbindo.site/',
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
        },
      );
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }

      if (seekSec > 2 && seekSec < ctrl.value.duration.inSeconds - 5) {
        await ctrl.seekTo(Duration(seconds: seekSec));
      }
      await ctrl.setPlaybackSpeed(_playbackSpeed);
      await ctrl.play();

      ctrl.addListener(_onPlayerUpdate);
      setState(() {
        _controller = ctrl;
        _isResolving = false;
      });
      _scheduleHideControls();
      _startSaveTimer();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isResolving = false;
        _hasError = true;
        _errorMessage = 'Gagal memutar video. Coba lagi dalam beberapa saat.';
      });
    }
  }

  void _onPlayerUpdate() {
    if (!mounted) return;
    setState(() {});
  }

  void _startSaveTimer() {
    _saveTimer?.cancel();
    _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) => _saveProgressNow());
  }

  void _saveProgressNow() {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final posSec = ctrl.value.position.inSeconds;
    final durSec = ctrl.value.duration.inSeconds;
    if (posSec < 3 || posSec == _lastSavedSec) return;
    _lastSavedSec = posSec;
    UserStorageService.instance.saveProgress(
      movie: _currentMovie,
      cleanTitle: CatalogService.instance.cleanTitle(_currentMovie),
      episodeLabel: _currentEp?.label ?? '',
      currentTimeSec: posSec,
      durationSec: durSec,
    );
  }

  void _scheduleHideControls() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 3500), () {
      if (!mounted || _showEpisodeDrawer) return;
      if (_controller?.value.isPlaying == true) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _scheduleHideControls();
  }

  void _togglePlay() {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    HapticFeedback.lightImpact();
    if (ctrl.value.isPlaying) {
      ctrl.pause();
      setState(() => _showControls = true);
      _hideTimer?.cancel();
    } else {
      ctrl.play();
      _scheduleHideControls();
    }
  }

  void _seekRelative(int deltaSec) {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    HapticFeedback.selectionClick();
    final target = ctrl.value.position + Duration(seconds: deltaSec);
    final clamped = Duration(
      milliseconds: target.inMilliseconds.clamp(0, ctrl.value.duration.inMilliseconds),
    );
    ctrl.seekTo(clamped);
    _seekBadgeTimer?.cancel();
    setState(() {
      _seekBadge = deltaSec > 0 ? '+${deltaSec}d' : '${deltaSec}d';
    });
    _seekBadgeTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _seekBadge = null);
    });
    _scheduleHideControls();
  }

  void _cycleFitMode() {
    setState(() {
      if (_fitMode == BoxFit.contain) {
        _fitMode = BoxFit.cover;
      } else if (_fitMode == BoxFit.cover) {
        _fitMode = BoxFit.fill;
      } else {
        _fitMode = BoxFit.contain;
      }
    });
    _scheduleHideControls();
  }

  String get _fitLabel {
    if (_fitMode == BoxFit.cover) return 'Zoom';
    if (_fitMode == BoxFit.fill) return 'Penuh';
    return 'Fit';
  }

  void _cycleSpeed() {
    const speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
    final idx = speeds.indexOf(_playbackSpeed);
    final next = speeds[(idx + 1) % speeds.length];
    _playbackSpeed = next;
    _controller?.setPlaybackSpeed(next);
    setState(() {});
    _scheduleHideControls();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    final initialized = ctrl != null && ctrl.value.isInitialized;
    final cleanTitle = CatalogService.instance.cleanTitle(_currentMovie);
    final epLabel = _currentEp?.label ?? '';
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Video surface
          if (initialized)
            FittedBox(
              fit: _fitMode,
              child: SizedBox(
                width: ctrl.value.size.width,
                height: ctrl.value.size.height,
                child: VideoPlayer(ctrl),
              ),
            )
          else
            const ColoredBox(color: Colors.black),

          // Gesture layer (tap to toggle controls, double-tap left/right to seek)
          if (!_showEpisodeDrawer)
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _toggleControls,
              onDoubleTapDown: (details) {
                if (details.globalPosition.dx < width * 0.45) {
                  _seekRelative(-10);
                } else {
                  _seekRelative(10);
                }
              },
              onDoubleTap: () {},
              child: const SizedBox.expand(),
            ),

          // Loading / Buffering indicator
          if (_isResolving || (initialized && ctrl.value.isBuffering))
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3.2),
                ],
              ),
            ),

          // Error overlay
          if (_hasError)
            Container(
              color: Colors.black87,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.primary, size: 46),
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                        child: const Text('Kembali'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () => _loadStream(_currentMovie),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // Double-tap seek feedback pill
          if (_seekBadge != null)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  _seekBadge!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),

          // Controls overlay
          if (!_hasError)
            IgnorePointer(
              ignoring: !_showControls,
              child: AnimatedOpacity(
                opacity: _showControls ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 220),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.25, 0.7, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.78),
                        Colors.black.withValues(alpha: 0.22),
                        Colors.black.withValues(alpha: 0.22),
                        Colors.black.withValues(alpha: 0.86),
                      ],
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: SafeArea(
                    child: Column(
                      children: [
                        // Top bar
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    cleanTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (epLabel.isNotEmpty)
                                    Text(
                                      epLabel,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: _cycleSpeed,
                              style: TextButton.styleFrom(foregroundColor: Colors.white),
                              child: Text(
                                '${_playbackSpeed}x',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _cycleFitMode,
                              style: TextButton.styleFrom(foregroundColor: Colors.white),
                              icon: const Icon(Icons.aspect_ratio_rounded, size: 18),
                              label: Text(
                                _fitLabel,
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (widget.episodes.length > 1)
                              TextButton.icon(
                                onPressed: () {
                                  _hideTimer?.cancel();
                                  setState(() => _showEpisodeDrawer = true);
                                },
                                style: TextButton.styleFrom(foregroundColor: Colors.white),
                                icon: const Icon(Icons.video_library_rounded, size: 18),
                                label: const Text(
                                  'Episode',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        // Center playback buttons
                        if (initialized)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_hasPrevEp) ...[
                                IconButton(
                                  onPressed: () =>
                                      _loadStream(widget.episodes[_currentEpIndex - 1].movie),
                                  icon: const Icon(Icons.skip_previous_rounded,
                                      color: Colors.white, size: 34),
                                ),
                                const SizedBox(width: 14),
                              ],
                              IconButton(
                                onPressed: () => _seekRelative(-10),
                                icon: const Icon(Icons.replay_10_rounded,
                                    color: Colors.white, size: 38),
                              ),
                              const SizedBox(width: 28),
                              GestureDetector(
                                onTap: _togglePlay,
                                child: Container(
                                  width: 66,
                                  height: 66,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.9),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    ctrl.value.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 28),
                              IconButton(
                                onPressed: () => _seekRelative(10),
                                icon: const Icon(Icons.forward_10_rounded,
                                    color: Colors.white, size: 38),
                              ),
                              if (_hasNextEp) ...[
                                const SizedBox(width: 14),
                                IconButton(
                                  onPressed: () =>
                                      _loadStream(widget.episodes[_currentEpIndex + 1].movie),
                                  icon: const Icon(Icons.skip_next_rounded,
                                      color: Colors.white, size: 34),
                                ),
                              ],
                            ],
                          ),
                        const Spacer(),
                        // Bottom seek bar
                        if (initialized)
                          Row(
                            children: [
                              Text(
                                _formatDuration(ctrl.value.position),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 3.5,
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 7,
                                    ),
                                    activeTrackColor: AppColors.primary,
                                    inactiveTrackColor: Colors.white24,
                                    thumbColor: AppColors.primaryBright,
                                    overlayColor: AppColors.primary.withValues(alpha: 0.25),
                                  ),
                                  child: Slider(
                                    min: 0,
                                    max: ctrl.value.duration.inMilliseconds
                                        .toDouble()
                                        .clamp(1, double.infinity),
                                    value: ctrl.value.position.inMilliseconds
                                        .toDouble()
                                        .clamp(
                                          0,
                                          ctrl.value.duration.inMilliseconds
                                              .toDouble()
                                              .clamp(1, double.infinity),
                                        ),
                                    onChanged: (v) {
                                      ctrl.seekTo(Duration(milliseconds: v.round()));
                                      _scheduleHideControls();
                                    },
                                  ),
                                ),
                              ),
                              Text(
                                _formatDuration(ctrl.value.duration),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Episode drawer (right side)
          if (_showEpisodeDrawer)
            Positioned.fill(
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _showEpisodeDrawer = false);
                        _scheduleHideControls();
                      },
                      child: Container(color: Colors.black54),
                    ),
                  ),
                  Container(
                    width: 300,
                    color: AppColors.surface.withValues(alpha: 0.96),
                    padding: const EdgeInsets.all(14),
                    child: SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Daftar Episode',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  setState(() => _showEpisodeDrawer = false);
                                  _scheduleHideControls();
                                },
                                icon: const Icon(Icons.close_rounded, color: Colors.white),
                              ),
                            ],
                          ),
                          const Divider(color: Colors.white12),
                          Expanded(
                            child: ListView.builder(
                              itemCount: widget.episodes.length,
                              itemBuilder: (context, index) {
                                final ep = widget.episodes[index];
                                final isCurrent = index == _currentEpIndex;
                                return ListTile(
                                  dense: true,
                                  selected: isCurrent,
                                  selectedTileColor: AppColors.primary.withValues(alpha: 0.18),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  title: Text(
                                    ep.label,
                                    style: TextStyle(
                                      color: isCurrent ? AppColors.primaryBright : Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  subtitle: Text(
                                    ep.movie.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                                  ),
                                  trailing: isCurrent
                                      ? const Icon(Icons.graphic_eq_rounded,
                                          color: AppColors.primaryBright, size: 18)
                                      : const Icon(Icons.play_arrow_rounded,
                                          color: Colors.white54, size: 20),
                                  onTap: () {
                                    setState(() => _showEpisodeDrawer = false);
                                    _loadStream(ep.movie);
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
