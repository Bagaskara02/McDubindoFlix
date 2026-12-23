import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/movie.dart';
import '../services/catalog_service.dart';
import '../theme/app_theme.dart';
import '../widgets/poster_card.dart';

class DiscoverScreen extends StatefulWidget {
  final String selectedCategory;
  final void Function(String category) onSelectCategory;
  final void Function(Movie movie) onOpenDetail;

  const DiscoverScreen({
    super.key,
    required this.selectedCategory,
    required this.onSelectCategory,
    required this.onOpenDetail,
  });

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  String _sortBy = 'popular'; // popular | latest | az

  static const _categories = <Map<String, String>>[
    {'key': 'popular', 'label': 'Populer'},
    {'key': 'latest', 'label': 'Terbaru'},
    {'key': 'drakor', 'label': 'Drakor'},
    {'key': 'series', 'label': 'Series'},
    {'key': 'movies', 'label': 'Film'},
    {'key': 'boxoffice', 'label': 'Box Office'},
    {'key': 'netflix', 'label': 'Netflix'},
    {'key': 'disney', 'label': 'Disney+'},
  ];

  List<Movie> _getList(CatalogBundle b) {
    List<Movie> base;
    switch (widget.selectedCategory) {
      case 'latest':
        base = b.latest;
        break;
      case 'drakor':
        base = b.drakor;
        break;
      case 'series':
        base = b.series;
        break;
      case 'movies':
        base = b.movies;
        break;
      case 'boxoffice':
        base = b.boxOffice;
        break;
      case 'netflix':
        base = b.netflix;
        break;
      case 'disney':
        base = b.disney;
        break;
      default:
        base = b.popular;
    }

    final list = List<Movie>.from(base);
    if (_sortBy == 'popular') {
      list.sort((a, b) => b.views.compareTo(a.views));
    } else if (_sortBy == 'latest') {
      list.sort((a, b) => (b.scrapedAt).compareTo(a.scrapedAt));
    } else if (_sortBy == 'az') {
      final catalog = CatalogService.instance;
      list.sort((a, b) => catalog
          .cleanTitle(a)
          .toLowerCase()
          .compareTo(catalog.cleanTitle(b).toLowerCase()));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final catalog = CatalogService.instance;
    final topPad = MediaQuery.paddingOf(context).top;
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 900 ? 5 : (width >= 600 ? 4 : 3);
    const spacing = 10.0;
    final cardWidth = (width - 32 - spacing * (cols - 1)) / cols;
    final cardHeight = cardWidth * 1.44;

    return ListenableBuilder(
      listenable: catalog,
      builder: (context, _) {
        final bundle = catalog.bundle;
        final items = bundle == null ? const <Movie>[] : _getList(bundle);

        return RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surfaceElevated,
          onRefresh: () => catalog.refresh(silent: true),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            cacheExtent: 800,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, topPad + 14, 12, 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Jelajah Katalog',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        color: AppColors.surfaceElevated,
                        initialValue: _sortBy,
                        onSelected: (v) {
                          HapticFeedback.selectionClick();
                          setState(() => _sortBy = v);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'popular', child: Text('Terpopuler')),
                          PopupMenuItem(value: 'latest', child: Text('Terbaru')),
                          PopupMenuItem(value: 'az', child: Text('Judul A - Z')),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.sort_rounded, size: 16, color: Colors.white70),
                              const SizedBox(width: 4),
                              Text(
                                _sortBy == 'popular'
                                    ? 'Populer'
                                    : (_sortBy == 'latest' ? 'Terbaru' : 'A-Z'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final selected = cat['key'] == widget.selectedCategory;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.onSelectCategory(cat['key']!);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 190),
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primaryBright
                                  : Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Text(
                            cat['label']!,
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
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Text(
                    '${items.length} judul tersedia',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ),
              ),
              if (items.isEmpty)
                const SliverFillRemaining(
                  child: Center(
                    child: Text(
                      'Belum ada judul di kategori ini.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: spacing,
                      mainAxisSpacing: 14,
                      mainAxisExtent: cardHeight + 40,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final movie = items[index];
                        return PosterCard(
                          movie: movie,
                          width: cardWidth,
                          height: cardHeight,
                          onTap: () => widget.onOpenDetail(movie),
                        );
                      },
                      childCount: items.length,
                      addAutomaticKeepAlives: false,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
