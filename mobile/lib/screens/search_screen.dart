import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/movie.dart';
import '../services/catalog_service.dart';
import '../theme/app_theme.dart';
import '../widgets/poster_card.dart';

class SearchScreen extends StatefulWidget {
  final void Function(Movie movie) onOpenDetail;

  const SearchScreen({super.key, required this.onOpenDetail});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<Movie> _results = const [];

  static const _quickTags = [
    'Korea',
    'Spider-Man',
    'Netflix',
    'Disney',
    '2026',
    '2025',
    'Box Office',
    'Action',
    'Horror',
  ];

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      final q = value.trim();
      setState(() {
        _query = q;
        _results = q.isEmpty ? const [] : CatalogService.instance.search(q);
      });
    });
  }

  void _applyQuickTag(String tag) {
    HapticFeedback.selectionClick();
    _controller.text = tag;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: tag.length),
    );
    _debounce?.cancel();
    setState(() {
      _query = tag;
      _results = CatalogService.instance.search(tag);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 900 ? 5 : (width >= 600 ? 4 : 3);
    const spacing = 10.0;
    final cardWidth = (width - 32 - spacing * (cols - 1)) / cols;
    final cardHeight = cardWidth * 1.44;
    final suggestions = CatalogService.instance.bundle?.trending.take(12).toList() ?? const [];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, topPad + 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cari Film & Series',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _controller,
                  onChanged: _onQueryChanged,
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5),
                  decoration: InputDecoration(
                    hintText: 'Cari judul film, drakor, atau series...',
                    hintStyle: const TextStyle(color: AppColors.textMuted),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecondary),
                    suffixIcon: _controller.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _controller.clear();
                              _onQueryChanged('');
                            },
                            icon: const Icon(Icons.close_rounded, color: Colors.white70),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceElevated,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _quickTags.map((tag) {
                    return ActionChip(
                      onPressed: () => _applyQuickTag(tag),
                      backgroundColor: AppColors.surface,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      label: Text(
                        tag,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        if (_query.isEmpty) ...[
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Text(
                'Paling Banyak Dicari',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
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
                  final movie = suggestions[index];
                  return PosterCard(
                    movie: movie,
                    width: cardWidth,
                    height: cardHeight,
                    onTap: () => widget.onOpenDetail(movie),
                  );
                },
                childCount: suggestions.length,
                addAutomaticKeepAlives: false,
              ),
            ),
          ),
        ] else if (_results.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.search_off_rounded, color: AppColors.textMuted, size: 52),
                  const SizedBox(height: 10),
                  Text(
                    'Tidak ditemukan hasil untuk "$_query"',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                  ),
                ],
              ),
            ),
          )
        else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Text(
                '${_results.length} hasil untuk "$_query"',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
              ),
            ),
          ),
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
                  final movie = _results[index];
                  return PosterCard(
                    movie: movie,
                    width: cardWidth,
                    height: cardHeight,
                    onTap: () => widget.onOpenDetail(movie),
                  );
                },
                childCount: _results.length,
                addAutomaticKeepAlives: false,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
