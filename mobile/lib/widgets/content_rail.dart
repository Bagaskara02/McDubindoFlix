import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../models/movie.dart';
import '../theme/app_theme.dart';
import 'poster_card.dart';

class ContentRail extends StatelessWidget {
  final String title;
  final List<Movie> items;
  final VoidCallback? onSeeAll;
  final void Function(Movie movie) onTapMovie;
  final String railId;
  final bool isTop10;

  const ContentRail({
    super.key,
    required this.title,
    required this.items,
    required this.onTapMovie,
    required this.railId,
    this.onSeeAll,
    this.isTop10 = false,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (onSeeAll != null)
                  TextButton(
                    onPressed: onSeeAll,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lihat Semua',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        SizedBox(width: 2),
                        Icon(Icons.chevron_right_rounded, size: 17),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: isTop10 ? 186 : 226,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              cacheExtent: 600,
              addAutomaticKeepAlives: false,
              itemCount: isTop10 ? items.take(10).length : items.length,
              separatorBuilder: (_, __) => SizedBox(width: isTop10 ? 6 : 11),
              itemBuilder: (context, index) {
                final movie = items[index];
                if (isTop10) {
                  return Top10PosterCard(
                    rank: index + 1,
                    movie: movie,
                    onTap: () => onTapMovie(movie),
                  );
                }
                return PosterCard(
                  movie: movie,
                  onTap: () => onTapMovie(movie),
                  heroTag: '${railId}_${movie.uniqueKey}_$index',
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ContinueWatchingRail extends StatelessWidget {
  final List<WatchHistoryItem> items;
  final void Function(WatchHistoryItem item) onResume;

  const ContinueWatchingRail({
    super.key,
    required this.items,
    required this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 18, 16, 10),
            child: Text(
              'Lanjutkan Menonton',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          SizedBox(
            height: 224,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              cacheExtent: 500,
              addAutomaticKeepAlives: false,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 11),
              itemBuilder: (context, index) {
                final item = items[index];
                final sub = item.episodeLabel.isNotEmpty
                    ? '${item.episodeLabel} • ${item.percent}%'
                    : 'Progres ${item.percent}%';
                return PosterCard(
                  movie: item.movie,
                  onTap: () => onResume(item),
                  progressPercent: item.percent.toDouble(),
                  badgeOverride: 'LANJUT',
                  subtitleOverride: sub,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ShimmerHomeSkeleton extends StatelessWidget {
  const ShimmerHomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final h = (MediaQuery.sizeOf(context).height * 0.56).clamp(380.0, 490.0);
    return Shimmer.fromColors(
      baseColor: const Color(0xFF14141B),
      highlightColor: const Color(0xFF232330),
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: h, width: double.infinity, color: Colors.white),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                height: 20,
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 186,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 4,
                separatorBuilder: (_, __) => const SizedBox(width: 11),
                itemBuilder: (_, __) => Container(
                  width: 126,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                height: 20,
                width: 140,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 186,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 4,
                separatorBuilder: (_, __) => const SizedBox(width: 11),
                itemBuilder: (_, __) => Container(
                  width: 126,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
