import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';

import '../models/movie.dart';
import '../services/catalog_service.dart';
import '../theme/app_theme.dart';

class PosterCard extends StatefulWidget {
  final Movie movie;
  final VoidCallback onTap;
  final double width;
  final double height;
  final double? progressPercent;
  final String? subtitleOverride;
  final String? badgeOverride;
  final bool showTitleBelow;
  final String? heroTag;

  const PosterCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.width = 128,
    this.height = 186,
    this.progressPercent,
    this.subtitleOverride,
    this.badgeOverride,
    this.showTitleBelow = true,
    this.heroTag,
  });

  @override
  State<PosterCard> createState() => _PosterCardState();
}

class _PosterCardState extends State<PosterCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final catalog = CatalogService.instance;
    final cleanTitle = catalog.cleanTitle(widget.movie);
    final epCount = catalog.getEpisodesForMovie(widget.movie).length;
    final badge = widget.badgeOverride ?? (epCount >= 2 ? '$epCount Eps' : 'DUB INDO');

    Widget posterContent = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06), width: 0.7),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.movie.hasValidThumbnail)
            CachedNetworkImage(
              imageUrl: widget.movie.thumbnail,
              fit: BoxFit.cover,
              memCacheWidth: 340,
              fadeInDuration: const Duration(milliseconds: 180),
              placeholder: (_, __) => _PosterPlaceholder(title: cleanTitle),
              errorWidget: (_, __, ___) => _PosterFallback(title: cleanTitle),
            )
          else
            _PosterFallback(title: cleanTitle),
          // Soft bottom vignette
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.55, 1.0],
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.78),
                  ],
                ),
              ),
            ),
          ),
          // Top badge
          Positioned(
            top: 7,
            left: 7,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
              decoration: BoxDecoration(
                color: epCount >= 2
                    ? AppColors.primary.withValues(alpha: 0.92)
                    : Colors.black.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 0.6,
                ),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
          // Progress bar for continue watching
          if (widget.progressPercent != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 3.5,
                color: Colors.white.withValues(alpha: 0.22),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (widget.progressPercent! / 100.0).clamp(0.04, 1.0),
                  child: Container(color: AppColors.primary),
                ),
              ),
            )
          else if (widget.movie.duration.isNotEmpty)
            Positioned(
              right: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.68),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  widget.movie.duration,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (widget.heroTag != null) {
      posterContent = Hero(
        tag: widget.heroTag!,
        child: posterContent,
      );
    }

    return RepaintBoundary(
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: SizedBox(
            width: widget.width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                posterContent,
                if (widget.showTitleBelow) ...[
                  const SizedBox(height: 6),
                  Text(
                    cleanTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  if (widget.subtitleOverride != null)
                    Text(
                      widget.subtitleOverride!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10.5,
                      ),
                    )
                  else if (widget.movie.releaseYear.isNotEmpty || widget.movie.views > 0)
                    Text(
                      [
                        if (widget.movie.releaseYear.isNotEmpty) widget.movie.releaseYear,
                        if (widget.movie.views > 0) '${widget.movie.formattedViews} ditonton',
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Top10PosterCard extends StatelessWidget {
  final int rank;
  final Movie movie;
  final VoidCallback onTap;

  const Top10PosterCard({
    super.key,
    required this.rank,
    required this.movie,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rankStr = rank.toString();
    final leftOffset = rank >= 10 ? 52.0 : 40.0;

    return RepaintBoundary(
      child: SizedBox(
        width: leftOffset + 120,
        height: 184,
        child: Stack(
          alignment: Alignment.bottomLeft,
          children: [
            Positioned(
              left: 0,
              bottom: -8,
              child: IgnorePointer(
                child: Stack(
                  children: [
                    Text(
                      rankStr,
                      style: TextStyle(
                        fontSize: rank >= 10 ? 96 : 112,
                        fontWeight: FontWeight.w900,
                        height: 0.9,
                        letterSpacing: -6,
                        foreground: Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 3.2
                          ..color = Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                    Text(
                      rankStr,
                      style: const TextStyle(
                        fontSize: 112,
                        fontWeight: FontWeight.w900,
                        height: 0.9,
                        letterSpacing: -6,
                        color: AppColors.background,
                      ).copyWith(fontSize: rank >= 10 ? 96 : 112),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: leftOffset,
              top: 4,
              child: PosterCard(
                movie: movie,
                onTap: onTap,
                width: 116,
                height: 170,
                showTitleBelow: false,
                heroTag: 'top10_${movie.uniqueKey}_$rank',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosterPlaceholder extends StatelessWidget {
  final String title;
  const _PosterPlaceholder({required this.title});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF171720),
      highlightColor: const Color(0xFF262634),
      child: Container(color: const Color(0xFF171720)),
    );
  }
}

class _PosterFallback extends StatelessWidget {
  final String title;
  const _PosterFallback({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B1218), Color(0xFF14141F)],
        ),
      ),
      padding: const EdgeInsets.all(10),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.movie_rounded, color: Colors.white54, size: 28),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
