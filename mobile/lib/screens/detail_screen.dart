import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/movie.dart';
import '../services/catalog_service.dart';
import '../services/user_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/content_rail.dart';
import 'player_screen.dart';

class DetailScreen extends StatefulWidget {
  final Movie movie;

  const DetailScreen({super.key, required this.movie});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  bool _descExpanded = false;
  int? _selectedSeason;

  String _formatSec(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _openPlayer(Movie movie, List<EpisodeItem> episodes, {int initialSec = 0}) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => PlayerScreen(
          initialMovie: movie,
          episodes: episodes,
          initialPositionSec: initialSec,
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 220),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = CatalogService.instance;
    final storage = UserStorageService.instance;
    final movie = widget.movie;
    final cleanTitle = catalog.cleanTitle(movie);
    final episodes = catalog.getEpisodesForMovie(movie);
    final isSeries = episodes.length >= 2;
    final related = catalog.getRelatedMovies(movie, limit: 12);

    // Grouping season
    final seasons = episodes.map((e) => e.season).toSet().toList()..sort();
    final activeSeason = _selectedSeason ?? (seasons.isNotEmpty ? seasons.first : 1);
    final visibleEpisodes =
        isSeries ? episodes.where((e) => e.season == activeSeason).toList() : const <EpisodeItem>[];

    final description = movie.description
        .replaceAll(RegExp(r'[\u200B-\u200D\uFEFF\u2060]'), '')
        .replaceAll(RegExp(r'Download:.*$', caseSensitive: false), '')
        .trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: storage,
        builder: (context, _) {
          final isSaved = storage.isInWatchlist(movie);
          final progress = storage.getProgressFor(movie);
          final playTarget = (progress != null && isSeries) ? progress.movie : movie;
          final playLabel = progress != null && progress.currentTimeSec > 10
              ? 'Lanjutkan (${_formatSec(progress.currentTimeSec)})'
              : (isSeries ? 'Putar Episode 1' : 'Putar Sekarang');

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Backdrop header
              SliverAppBar(
                expandedHeight: 330,
                pinned: true,
                backgroundColor: AppColors.background,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: CircleAvatar(
                    backgroundColor: Colors.black.withValues(alpha: 0.55),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (movie.hasValidThumbnail)
                        CachedNetworkImage(
                          imageUrl: movie.thumbnail,
                          fit: BoxFit.cover,
                          memCacheWidth: 960,
                          errorWidget: (_, __, ___) => Container(color: AppColors.surface),
                        )
                      else
                        Container(color: AppColors.surface),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.45, 0.85, 1.0],
                            colors: [
                              Colors.black.withValues(alpha: 0.5),
                              Colors.transparent,
                              AppColors.background.withValues(alpha: 0.86),
                              AppColors.background,
                            ],
                          ),
                        ),
                      ),
                      // Center play button affordance
                      Center(
                        child: GestureDetector(
                          onTap: () => _openPlayer(
                            playTarget,
                            episodes,
                            initialSec: progress?.currentTimeSec ?? 0,
                          ),
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white70, width: 2),
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 38,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tags row
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _Badge(label: 'DUB INDO', color: AppColors.primary),
                          if (isSeries)
                            _Badge(
                              label: 'SERIES • ${episodes.length} EPS',
                              color: const Color(0xFF2B2B3A),
                            ),
                          if (movie.releaseYear.isNotEmpty)
                            _Badge(label: movie.releaseYear, color: const Color(0xFF2B2B3A)),
                          if (movie.duration.isNotEmpty)
                            _Badge(label: movie.duration, color: const Color(0xFF2B2B3A)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        cleanTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          height: 1.15,
                        ),
                      ),
                      if (movie.views > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${movie.formattedViews} kali ditonton${movie.timeAgo.isNotEmpty ? ' • ${movie.timeAgo}' : ''}',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                        ),
                      ],
                      const SizedBox(height: 16),
                      // Primary play button
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            _openPlayer(
                              playTarget,
                              episodes,
                              initialSec: progress?.currentTimeSec ?? 0,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 26),
                          label: Text(
                            playLabel,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Secondary Daftar Saya button
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            HapticFeedback.selectionClick();
                            final added = await storage.toggleWatchlist(movie);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    added
                                        ? 'Tersimpan di Daftar Saya'
                                        : 'Dihapus dari Daftar Saya',
                                  ),
                                  duration: const Duration(milliseconds: 1400),
                                ),
                              );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: AppColors.surfaceElevated,
                            side: BorderSide(
                              color: isSaved
                                  ? AppColors.primary
                                  : Colors.white.withValues(alpha: 0.14),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: Icon(
                            isSaved ? Icons.check_rounded : Icons.add_rounded,
                            color: isSaved ? AppColors.primaryBright : Colors.white,
                          ),
                          label: Text(
                            isSaved ? 'Ada di Daftar Saya' : 'Tambah ke Daftar Saya',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      if (description.isNotEmpty && description != '.') ...[
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: () => setState(() => _descExpanded = !_descExpanded),
                          child: Text(
                            description,
                            maxLines: _descExpanded ? null : 3,
                            overflow: _descExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13.5,
                              height: 1.48,
                            ),
                          ),
                        ),
                        if (description.length > 140)
                          TextButton(
                            onPressed: () => setState(() => _descExpanded = !_descExpanded),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: AppColors.primaryBright,
                            ),
                            child: Text(_descExpanded ? 'Ringkas' : 'Selengkapnya'),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              // Episodes selector
              if (isSeries) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Daftar Episode',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (seasons.length > 1)
                          DropdownButton<int>(
                            value: activeSeason,
                            dropdownColor: AppColors.surfaceElevated,
                            underline: const SizedBox.shrink(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                            items: seasons
                                .map((s) => DropdownMenuItem(value: s, child: Text('Season $s')))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedSeason = val);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: visibleEpisodes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final ep = visibleEpisodes[index];
                      final epProg = storage.getProgressFor(ep.movie);
                      return InkWell(
                        onTap: () => _openPlayer(
                          ep.movie,
                          episodes,
                          initialSec: epProg?.currentTimeSec ?? 0,
                        ),
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: SizedBox(
                                  width: 100,
                                  height: 58,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      if (ep.movie.hasValidThumbnail)
                                        CachedNetworkImage(
                                          imageUrl: ep.movie.thumbnail,
                                          fit: BoxFit.cover,
                                          memCacheWidth: 240,
                                          errorWidget: (_, __, ___) =>
                                              Container(color: AppColors.surfaceElevated),
                                        )
                                      else
                                        Container(color: AppColors.surfaceElevated),
                                      Container(
                                        color: Colors.black.withValues(alpha: 0.25),
                                        child: const Icon(
                                          Icons.play_arrow_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                      ),
                                      if (epProg != null)
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 0,
                                          child: LinearProgressIndicator(
                                            value: (epProg.percent / 100).clamp(0.05, 1.0),
                                            minHeight: 3,
                                            backgroundColor: Colors.white24,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ep.label,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      ep.movie.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                    if (ep.movie.duration.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        ep.movie.duration,
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.play_circle_outline_rounded,
                                color: Colors.white70,
                                size: 24,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              // Related movies rail
              SliverToBoxAdapter(
                child: ContentRail(
                  railId: 'related_${movie.uniqueKey}',
                  title: 'Mungkin Kamu Juga Suka',
                  items: related,
                  onTapMovie: (m) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => DetailScreen(movie: m)),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 36)),
            ],
          );
        },
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
