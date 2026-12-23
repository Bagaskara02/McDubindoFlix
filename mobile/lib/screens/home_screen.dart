import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/movie.dart';
import '../services/catalog_service.dart';
import '../services/user_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/content_rail.dart';
import '../widgets/hero_billboard.dart';
import '../widgets/poster_card.dart';

class HomeScreen extends StatefulWidget {
  final void Function(Movie movie) onOpenDetail;
  final void Function(Movie movie, {int initialSec}) onOpenPlayer;
  final void Function(String categoryKey) onSeeCategory;
  final VoidCallback onOpenSearch;

  const HomeScreen({
    super.key,
    required this.onOpenDetail,
    required this.onOpenPlayer,
    required this.onSeeCategory,
    required this.onOpenSearch,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  double _headerOpacity = 0.0;
  String _activeChip = 'Semua';

  static const _chips = [
    'Semua',
    'Drakor',
    'Series',
    'Film',
    'Netflix',
    'Disney+',
    'Box Office',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final next = (_scrollController.offset / 180).clamp(0.0, 1.0);
    if ((next - _headerOpacity).abs() > 0.04) {
      setState(() => _headerOpacity = next);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatUpdatedBadge(String iso) {
    if (iso.isEmpty) return 'Live';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return 'Live';
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 60) return 'Baru';
    if (diff.inHours < 24) return 'Update hari ini';
    return 'Update ${diff.inDays}h lalu';
  }

  List<Movie> _itemsForChip(CatalogBundle b, String chip) {
    switch (chip) {
      case 'Drakor':
        return b.drakor;
      case 'Series':
        return b.series;
      case 'Film':
        return b.movies;
      case 'Netflix':
        return b.netflix;
      case 'Disney+':
        return b.disney;
      case 'Box Office':
        return b.boxOffice;
      default:
        return b.popular;
    }
  }

  String _chipToCategoryKey(String chip) {
    switch (chip) {
      case 'Drakor':
        return 'drakor';
      case 'Series':
        return 'series';
      case 'Film':
        return 'movies';
      case 'Netflix':
        return 'netflix';
      case 'Disney+':
        return 'disney';
      case 'Box Office':
        return 'boxoffice';
      default:
        return 'popular';
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = CatalogService.instance;
    final storage = UserStorageService.instance;

    return ListenableBuilder(
      listenable: Listenable.merge([catalog, storage]),
      builder: (context, _) {
        final bundle = catalog.bundle;

        if (bundle == null && catalog.isLoading) {
          return const ShimmerHomeSkeleton();
        }

        if (bundle == null && catalog.error != null) {
          return _ErrorState(
            message: catalog.error!,
            onRetry: () => catalog.refresh(silent: false),
          );
        }

        if (bundle == null) {
          return const ShimmerHomeSkeleton();
        }

        final heroList = _activeChip == 'Semua'
            ? bundle.heroItems
            : _itemsForChip(bundle, _activeChip)
                .where((m) => m.hasValidThumbnail)
                .take(6)
                .toList();

        return Stack(
          children: [
            RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surfaceElevated,
              edgeOffset: 90,
              onRefresh: () => catalog.refresh(silent: true),
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                cacheExtent: 900,
                slivers: [
                  SliverToBoxAdapter(
                    child: HeroBillboard(
                      items: heroList,
                      onPlay: (m) => widget.onOpenPlayer(m),
                      onDetail: widget.onOpenDetail,
                    ),
                  ),
                  // Filter chips
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 4),
                      child: SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _chips.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final label = _chips[index];
                            final selected = label == _activeChip;
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _activeChip = label);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.surfaceElevated.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.primaryBright
                                        : Colors.white.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    color: selected ? Colors.white : Colors.white70,
                                    fontSize: 12.5,
                                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  if (_activeChip == 'Semua') ...[
                    SliverToBoxAdapter(
                      child: ContinueWatchingRail(
                        items: storage.history,
                        onResume: (item) => widget.onOpenPlayer(
                          item.movie,
                          initialSec: item.currentTimeSec,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ContentRail(
                        railId: 'top10',
                        title: 'Top 10 Populer Hari Ini',
                        items: bundle.top10,
                        isTop10: true,
                        onTapMovie: widget.onOpenDetail,
                        onSeeAll: () => widget.onSeeCategory('popular'),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ContentRail(
                        railId: 'trending',
                        title: 'Sedang Trending',
                        items: bundle.trending.take(20).toList(),
                        onTapMovie: widget.onOpenDetail,
                        onSeeAll: () => widget.onSeeCategory('popular'),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ContentRail(
                        railId: 'latest',
                        title: 'Baru Ditambahkan',
                        items: bundle.latest.take(25).toList(),
                        onTapMovie: widget.onOpenDetail,
                        onSeeAll: () => widget.onSeeCategory('latest'),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ContentRail(
                        railId: 'drakor',
                        title: 'Drakor & Drama Asia Populer',
                        items: bundle.drakor.take(25).toList(),
                        onTapMovie: widget.onOpenDetail,
                        onSeeAll: () => widget.onSeeCategory('drakor'),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ContentRail(
                        railId: 'series',
                        title: 'Series & Serial TV',
                        items: bundle.series.take(25).toList(),
                        onTapMovie: widget.onOpenDetail,
                        onSeeAll: () => widget.onSeeCategory('series'),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ContentRail(
                        railId: 'boxoffice',
                        title: 'Box Office Blockbuster',
                        items: bundle.boxOffice.take(25).toList(),
                        onTapMovie: widget.onOpenDetail,
                        onSeeAll: () => widget.onSeeCategory('boxoffice'),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ContentRail(
                        railId: 'netflix',
                        title: 'Netflix Dub Indo',
                        items: bundle.netflix.take(25).toList(),
                        onTapMovie: widget.onOpenDetail,
                        onSeeAll: () => widget.onSeeCategory('netflix'),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ContentRail(
                        railId: 'disney',
                        title: 'Disney+ & Animasi',
                        items: bundle.disney.take(25).toList(),
                        onTapMovie: widget.onOpenDetail,
                        onSeeAll: () => widget.onSeeCategory('disney'),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ContentRail(
                        railId: 'popular',
                        title: 'Film Populer Lainnya',
                        items: bundle.movies.take(25).toList(),
                        onTapMovie: widget.onOpenDetail,
                        onSeeAll: () => widget.onSeeCategory('movies'),
                      ),
                    ),
                  ] else ...[
                    // Tampilan terfilter untuk chip aktif
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 12, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Daftar $_activeChip Populer',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => widget.onSeeCategory(
                                _chipToCategoryKey(_activeChip),
                              ),
                              child: const Text('Lihat Semua'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: _ResponsiveMovieGrid(
                        movies: _itemsForChip(bundle, _activeChip).take(30).toList(),
                        onTapMovie: widget.onOpenDetail,
                      ),
                    ),
                  ],
                  // Subtle catalog sync footer
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 28, 16, 110),
                      child: Center(
                        child: Text(
                          'Katalog dinamis • ${bundle.allContent.length} judul • ${_formatUpdatedBadge(bundle.updatedAt)}',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Floating frosted top bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: _headerOpacity * 16,
                    sigmaY: _headerOpacity * 16,
                  ),
                  child: Container(
                    padding: EdgeInsets.only(
                      top: MediaQuery.paddingOf(context).top + 6,
                      bottom: 10,
                      left: 16,
                      right: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background.withValues(
                        alpha: _headerOpacity * 0.84,
                      ),
                      border: Border(
                        bottom: BorderSide(
                          color: Colors.white.withValues(
                            alpha: _headerOpacity * 0.08,
                          ),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'M',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        const Text(
                          'McDubindo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const Text(
                          'Flix',
                          style: TextStyle(
                            color: AppColors.primaryBright,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const Spacer(),
                        if (catalog.isRefreshing)
                          const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        IconButton(
                          onPressed: widget.onOpenSearch,
                          icon: const Icon(Icons.search_rounded, color: Colors.white, size: 24),
                          tooltip: 'Cari',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ResponsiveMovieGrid extends StatelessWidget {
  final List<Movie> movies;
  final void Function(Movie movie) onTapMovie;

  const _ResponsiveMovieGrid({
    required this.movies,
    required this.onTapMovie,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 900 ? 5 : (width >= 600 ? 4 : 3);
    final spacing = 10.0;
    final cardWidth = (width - 32 - spacing * (cols - 1)) / cols;
    final cardHeight = cardWidth * 1.44;

    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: spacing,
        mainAxisSpacing: 14,
        mainAxisExtent: cardHeight + 40,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final m = movies[index];
          return PosterCard(
            movie: m,
            width: cardWidth,
            height: cardHeight,
            onTap: () => onTapMovie(m),
          );
        },
        childCount: movies.length,
        addAutomaticKeepAlives: false,
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, color: AppColors.primary, size: 54),
            const SizedBox(height: 16),
            const Text(
              'Katalog Belum Termuat',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
