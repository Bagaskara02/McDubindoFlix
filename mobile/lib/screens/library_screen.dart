import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/movie.dart';
import '../services/user_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/poster_card.dart';

class LibraryScreen extends StatefulWidget {
  final void Function(Movie movie) onOpenDetail;
  final void Function(Movie movie, {int initialSec}) onOpenPlayer;

  const LibraryScreen({
    super.key,
    required this.onOpenDetail,
    required this.onOpenPlayer,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _tab = 0; // 0 = Daftar Saya, 1 = Riwayat

  String _formatSec(int totalSec) {
    final h = totalSec ~/ 3600;
    final m = (totalSec % 3600) ~/ 60;
    final s = totalSec % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final storage = UserStorageService.instance;
    final topPad = MediaQuery.paddingOf(context).top;
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 900 ? 5 : (width >= 600 ? 4 : 3);
    const spacing = 10.0;
    final cardWidth = (width - 32 - spacing * (cols - 1)) / cols;
    final cardHeight = cardWidth * 1.44;

    return ListenableBuilder(
      listenable: storage,
      builder: (context, _) {
        final watchlist = storage.watchlist;
        final history = storage.history;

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
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Koleksi Saya',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        if (_tab == 1 && history.isNotEmpty)
                          TextButton.icon(
                            onPressed: () async {
                              await storage.clearHistory();
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primaryBright,
                            ),
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            label: const Text('Hapus Semua'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _SegmentButton(
                              label: 'Daftar Saya (${watchlist.length})',
                              active: _tab == 0,
                              onTap: () => setState(() => _tab = 0),
                            ),
                          ),
                          Expanded(
                            child: _SegmentButton(
                              label: 'Riwayat (${history.length})',
                              active: _tab == 1,
                              onTap: () => setState(() => _tab = 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_tab == 0)
              watchlist.isEmpty
                  ? const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyCollection(
                        icon: Icons.bookmark_border_rounded,
                        title: 'Daftar Saya Masih Kosong',
                        subtitle: 'Simpan film, series, atau drakor favoritmu agar mudah ditemukan lagi.',
                      ),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: spacing,
                          mainAxisSpacing: 14,
                          mainAxisExtent: cardHeight + 40,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final m = watchlist[index];
                            return PosterCard(
                              movie: m,
                              width: cardWidth,
                              height: cardHeight,
                              onTap: () => widget.onOpenDetail(m),
                            );
                          },
                          childCount: watchlist.length,
                        ),
                      ),
                    )
            else
              history.isEmpty
                  ? const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyCollection(
                        icon: Icons.history_rounded,
                        title: 'Belum Ada Riwayat Tontonan',
                        subtitle: 'Progres tontonanmu akan tersimpan otomatis saat memutar video.',
                      ),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                      sliver: SliverList.separated(
                        itemCount: history.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = history[index];
                          return Dismissible(
                            key: ValueKey('hist_${item.id}'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.delete_rounded, color: Colors.white),
                            ),
                            onDismissed: (_) => storage.removeHistory(item.id),
                            child: InkWell(
                              onTap: () => widget.onOpenPlayer(
                                item.movie,
                                initialSec: item.currentTimeSec,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.06),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: SizedBox(
                                        width: 108,
                                        height: 64,
                                        child: item.movie.hasValidThumbnail
                                            ? CachedNetworkImage(
                                                imageUrl: item.movie.thumbnail,
                                                fit: BoxFit.cover,
                                                memCacheWidth: 260,
                                                errorWidget: (_, __, ___) =>
                                                    Container(color: AppColors.surfaceElevated),
                                              )
                                            : Container(color: AppColors.surfaceElevated),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.cleanTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            [
                                              if (item.episodeLabel.isNotEmpty) item.episodeLabel,
                                              '${_formatSec(item.currentTimeSec)} • ${item.percent}%',
                                            ].join(' • '),
                                            style: const TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(99),
                                            child: LinearProgressIndicator(
                                              value: (item.percent / 100).clamp(0.03, 1.0),
                                              minHeight: 3.5,
                                              backgroundColor: Colors.white.withValues(alpha: 0.14),
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.play_circle_fill_rounded,
                                      color: Colors.white,
                                      size: 32,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
          ],
        );
      },
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 190),
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : AppColors.textSecondary,
            fontSize: 12.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _EmptyCollection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyCollection({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.textMuted, size: 54),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
