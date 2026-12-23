class Movie {
  final String id;
  final String title;
  final String slug;
  final String url;
  final String thumbnail;
  final String duration;
  final int views;
  final String description;
  final String category;
  final String timeAgo;
  final String uploader;
  final String scrapedAt;
  final List<String> tags;
  final bool isPopular;

  const Movie({
    required this.id,
    required this.title,
    required this.slug,
    required this.url,
    required this.thumbnail,
    required this.duration,
    required this.views,
    required this.description,
    required this.category,
    required this.timeAgo,
    required this.uploader,
    required this.scrapedAt,
    required this.tags,
    required this.isPopular,
  });

  factory Movie.fromJson(Map<String, dynamic> json) {
    final rawViews = json['views'];
    int parsedViews = 0;
    if (rawViews is int) {
      parsedViews = rawViews;
    } else if (rawViews is double) {
      parsedViews = rawViews.toInt();
    } else if (rawViews is String) {
      parsedViews = int.tryParse(rawViews.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    }

    final rawTags = json['tags'];
    final List<String> parsedTags = rawTags is List
        ? rawTags.map((e) => e.toString()).toList(growable: false)
        : const [];

    return Movie(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      thumbnail: (json['thumbnail'] ?? '').toString(),
      duration: (json['duration'] ?? '').toString(),
      views: parsedViews,
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      timeAgo: (json['time_ago'] ?? '').toString(),
      uploader: (json['uploader'] ?? '').toString(),
      scrapedAt: (json['scraped_at'] ?? '').toString(),
      tags: parsedTags,
      isPopular: json['is_popular'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'slug': slug,
        'url': url,
        'thumbnail': thumbnail,
        'duration': duration,
        'views': views,
        'description': description,
        'category': category,
        'time_ago': timeAgo,
        'uploader': uploader,
        'scraped_at': scrapedAt,
        'tags': tags,
        'is_popular': isPopular,
      };

  String get uniqueKey => id.isNotEmpty ? id : slug;

  bool get hasValidThumbnail {
    final t = thumbnail.trim().toLowerCase();
    return t.startsWith('http://') || t.startsWith('https://');
  }

  String get releaseYear {
    final match = RegExp(r'\b(19|20)\d{2}\b').firstMatch(title);
    return match?.group(0) ?? '';
  }

  String get formattedViews {
    if (views >= 1000000) {
      return '${(views / 1000000).toStringAsFixed(1)} jt';
    }
    if (views >= 1000) {
      return '${(views / 1000).toStringAsFixed(views >= 10000 ? 0 : 1)} rb';
    }
    return views.toString();
  }

  DateTime? get scrapedDate {
    if (scrapedAt.isEmpty) return null;
    return DateTime.tryParse(scrapedAt);
  }
}

class EpisodeItem {
  final Movie movie;
  final int season;
  final int episode;
  final String label;

  const EpisodeItem({
    required this.movie,
    required this.season,
    required this.episode,
    required this.label,
  });
}

class WatchHistoryItem {
  final String id;
  final String slug;
  final Movie movie;
  final String cleanTitle;
  final String episodeLabel;
  final int currentTimeSec;
  final int durationSec;
  final int percent;
  final int updatedAtMs;

  const WatchHistoryItem({
    required this.id,
    required this.slug,
    required this.movie,
    required this.cleanTitle,
    required this.episodeLabel,
    required this.currentTimeSec,
    required this.durationSec,
    required this.percent,
    required this.updatedAtMs,
  });

  factory WatchHistoryItem.fromJson(Map<String, dynamic> json) {
    return WatchHistoryItem(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      movie: Movie.fromJson(
        Map<String, dynamic>.from(json['movie'] as Map? ?? const {}),
      ),
      cleanTitle: (json['cleanTitle'] ?? '').toString(),
      episodeLabel: (json['episodeLabel'] ?? '').toString(),
      currentTimeSec: (json['currentTimeSec'] as num?)?.toInt() ?? 0,
      durationSec: (json['durationSec'] as num?)?.toInt() ?? 0,
      percent: (json['percent'] as num?)?.toInt() ?? 0,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'slug': slug,
        'movie': movie.toJson(),
        'cleanTitle': cleanTitle,
        'episodeLabel': episodeLabel,
        'currentTimeSec': currentTimeSec,
        'durationSec': durationSec,
        'percent': percent,
        'updatedAtMs': updatedAtMs,
      };
}

class CatalogBundle {
  final List<Movie> top10;
  final List<Movie> trending;
  final List<Movie> latest;
  final List<Movie> popular;
  final List<Movie> boxOffice;
  final List<Movie> netflix;
  final List<Movie> disney;
  final List<Movie> series;
  final List<Movie> movies;
  final List<Movie> drakor;
  final List<Movie> allContent;
  final Map<String, List<EpisodeItem>> seriesMap;
  final Map<String, String> movieToSeriesKey;
  final String updatedAt;
  final int totalStreamSources;

  const CatalogBundle({
    required this.top10,
    required this.trending,
    required this.latest,
    required this.popular,
    required this.boxOffice,
    required this.netflix,
    required this.disney,
    required this.series,
    required this.movies,
    required this.drakor,
    required this.allContent,
    required this.seriesMap,
    required this.movieToSeriesKey,
    required this.updatedAt,
    required this.totalStreamSources,
  });

  List<Movie> get heroItems {
    final seen = <String>{};
    final result = <Movie>[];
    for (final m in [...trending, ...latest, ...drakor.take(3), ...popular]) {
      if (!m.hasValidThumbnail) continue;
      final key = m.uniqueKey;
      if (seen.add(key)) {
        result.add(m);
        if (result.length >= 8) break;
      }
    }
    return result;
  }
}

class StreamResult {
  final String url;
  final bool isAlternative;
  final String? altTitle;

  const StreamResult({
    required this.url,
    this.isAlternative = false,
    this.altTitle,
  });
}
