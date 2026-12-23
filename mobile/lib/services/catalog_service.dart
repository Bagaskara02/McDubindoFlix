import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/movie.dart';
import 'catalog_parser.dart';

class CatalogService extends ChangeNotifier {
  CatalogService._();
  static final CatalogService instance = CatalogService._();

  static const String _primaryBase =
      'https://raw.githubusercontent.com/Bagaskara02/McDubindoFlix/main/public/data';
  static const String _mirrorBase =
      'https://cdn.jsdelivr.net/gh/Bagaskara02/McDubindoFlix@main/public/data';

  static const List<String> _catalogFiles = [
    'metadata.json',
    'trending.json',
    'latest.json',
    'popular.json',
    'boxoffice.json',
    'netflix.json',
    'disney.json',
    'series.json',
    'movies.json',
    'all_content.json',
  ];

  static const Duration _cacheMaxAge = Duration(minutes: 15);
  static const String _userAgent =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';

  CatalogBundle? _bundle;
  Map<String, String>? _streamSources;
  bool _isLoading = false;
  bool _isRefreshing = false;
  String? _error;
  bool _isInitialized = false;

  CatalogBundle? get bundle => _bundle;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String? get error => _error;
  bool get hasData => _bundle != null;

  Future<Directory> _getCacheDir() async {
    final tmp = await getTemporaryDirectory();
    final dir = Directory('${tmp.path}/mcdubindo_cache');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String?> _readCachedFile(Directory dir, String filename) async {
    final file = File('${dir.path}/$filename');
    if (await file.exists()) {
      return file.readAsString();
    }
    return null;
  }

  Future<void> _writeCachedFile(Directory dir, String filename, String content) async {
    try {
      final file = File('${dir.path}/$filename');
      await file.writeAsString(content, flush: false);
    } catch (_) {}
  }

  Future<bool> _isCacheStale(Directory dir) async {
    final file = File('${dir.path}/metadata.json');
    if (!await file.exists()) return true;
    final modified = await file.lastModified();
    return DateTime.now().difference(modified) > _cacheMaxAge;
  }

  Future<String?> _fetchFileWithFallback(String filename) async {
    final urls = [
      '$_primaryBase/$filename',
      '$_mirrorBase/$filename',
    ];
    for (final url in urls) {
      try {
        final res = await http
            .get(Uri.parse(url), headers: {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 20));
        if (res.statusCode == 200 && res.body.isNotEmpty) {
          return res.body;
        }
      } catch (_) {}
    }
    return null;
  }

  /// Stale-while-revalidate: load cached catalog immediately (<100ms), then refresh silently.
  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    final dir = await _getCacheDir();
    final cached = <String, String>{};
    for (final fn in _catalogFiles) {
      final data = await _readCachedFile(dir, fn);
      if (data != null && data.isNotEmpty) {
        cached[fn] = data;
      }
    }

    if (cached.containsKey('popular.json') || cached.containsKey('all_content.json')) {
      _bundle = await compute(parseCatalogInIsolate, cached);
      notifyListeners();

      if (await _isCacheStale(dir)) {
        unawaited(refresh(silent: true));
      }
    } else {
      await refresh(silent: false);
    }
  }

  Future<void> refresh({bool silent = false}) async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    if (!silent && _bundle == null) {
      _isLoading = true;
    }
    _error = null;
    notifyListeners();

    try {
      final dir = await _getCacheDir();
      final results = await Future.wait(
        _catalogFiles.map((fn) async {
          final body = await _fetchFileWithFallback(fn);
          if (body != null) {
            await _writeCachedFile(dir, fn, body);
            return MapEntry(fn, body);
          }
          final fallback = await _readCachedFile(dir, fn);
          return MapEntry(fn, fallback);
        }),
      );

      final rawMap = <String, String>{};
      for (final entry in results) {
        if (entry.value != null && entry.value!.isNotEmpty) {
          rawMap[entry.key] = entry.value!;
        }
      }

      if (rawMap.isEmpty) {
        if (_bundle == null) {
          _error = 'Tidak dapat terhubung ke server katalog. Periksa koneksi internet kamu lalu coba lagi.';
        }
      } else {
        _bundle = await compute(parseCatalogInIsolate, rawMap);
        _error = null;
      }
    } catch (e) {
      if (_bundle == null) {
        _error = 'Gagal memuat katalog terbaru: $e';
      }
    } finally {
      _isLoading = false;
      _isRefreshing = false;
      notifyListeners();
    }
  }

  List<EpisodeItem> getEpisodesForMovie(Movie movie) {
    final b = _bundle;
    if (b == null) return const [];
    String? key = b.movieToSeriesKey[movie.id] ?? b.movieToSeriesKey[movie.slug];
    if (key == null) {
      final info = extractSeriesInfo(movie.title);
      if (info != null) {
        final k = normalizeSeriesKey(info.seriesName);
        if (b.seriesMap.containsKey(k)) key = k;
      }
    }
    if (key != null) {
      return b.seriesMap[key] ?? const [];
    }
    return const [];
  }

  bool isSeries(Movie movie) => getEpisodesForMovie(movie).length >= 2;

  String cleanTitle(Movie movie) => getCleanTitle(movie);

  List<Movie> getRelatedMovies(Movie current, {int limit = 12}) {
    final b = _bundle;
    if (b == null) return const [];
    final source = isKoreanContent(current)
        ? [...b.drakor, ...b.popular]
        : (isSeries(current) ? [...b.series, ...b.popular] : [...b.popular, ...b.boxOffice]);
    final seen = <String>{current.uniqueKey};
    final result = <Movie>[];
    for (final m in source) {
      if (seen.add(m.uniqueKey)) {
        result.add(m);
        if (result.length >= limit) break;
      }
    }
    return result;
  }

  List<Movie> search(String query) {
    final b = _bundle;
    final trimmed = query.trim().toLowerCase();
    if (b == null || trimmed.isEmpty) return const [];

    final tokens = trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final matched = b.allContent.where((m) {
      final haystack =
          '${m.title} ${m.description} ${m.tags.join(' ')} ${m.category}'.toLowerCase();
      return tokens.every((token) => haystack.contains(token));
    }).toList();

    final seenSeries = <String>{};
    final seenIds = <String>{};
    final result = <Movie>[];
    for (final m in matched) {
      final key = b.movieToSeriesKey[m.id] ?? b.movieToSeriesKey[m.slug];
      if (key != null && (b.seriesMap[key]?.length ?? 0) >= 2) {
        if (seenSeries.add(key)) {
          final eps = b.seriesMap[key]!;
          final ep1 = eps.firstWhere((e) => e.episode == 1, orElse: () => eps.first);
          if (seenIds.add(ep1.movie.uniqueKey)) result.add(ep1.movie);
        }
      } else {
        if (seenIds.add(m.uniqueKey)) result.add(m);
      }
      if (result.length >= 120) break;
    }
    return result;
  }

  Future<Map<String, String>> _ensureStreamSources() async {
    if (_streamSources != null && _streamSources!.isNotEmpty) {
      return _streamSources!;
    }
    final dir = await _getCacheDir();
    var raw = await _readCachedFile(dir, 'stream_sources.json');
    if (raw == null || raw.isEmpty || await _isCacheStale(dir)) {
      final fetched = await _fetchFileWithFallback('stream_sources.json');
      if (fetched != null && fetched.isNotEmpty) {
        raw = fetched;
        await _writeCachedFile(dir, 'stream_sources.json', fetched);
      }
    }
    if (raw != null && raw.isNotEmpty) {
      _streamSources = await compute(parseStreamSourcesInIsolate, raw);
      return _streamSources!;
    }
    return const {};
  }

  List<String> _extractStreamsFromHtml(String html) {
    final sources = <String>{};
    final reSource = RegExp(r'''<source[^>]+src=['"]([^'"]+)['"]''', caseSensitive: false);
    for (final m in reSource.allMatches(html)) {
      var src = (m.group(1) ?? '').trim();
      if (src.isEmpty) continue;
      if (!src.startsWith('http')) {
        src = 'https://stream.dubbindo.site/${src.replaceFirst(RegExp(r'^/+'), '')}';
      }
      if (isValidVideoStream(src)) sources.add(src);
    }

    final reAttr = RegExp(r'''attr\(.+?src.+?['"]([^'"]+)['"]''', caseSensitive: false);
    for (final m in reAttr.allMatches(html)) {
      var src = (m.group(1) ?? '').trim();
      if (src.isEmpty) continue;
      if (!src.startsWith('http')) {
        src = 'https://stream.dubbindo.site/${src.replaceFirst(RegExp(r'^/+'), '')}';
      }
      if (isValidVideoStream(src)) sources.add(src);
    }

    final reDD = RegExp(r'driveduo/uploads/[a-f0-9\-]+/[a-f0-9\-]+', caseSensitive: false);
    for (final m in reDD.allMatches(html)) {
      sources.add('https://stream.dubbindo.site/${m.group(0)}');
    }

    final reUV = RegExp(r'''uvideoweb/movie/[^\s"'<>]+''', caseSensitive: false);
    for (final m in reUV.allMatches(html)) {
      sources.add('https://stream.dubbindo.site/${m.group(0)}');
    }

    return sources.toList(growable: false);
  }

  /// Resolves direct playable video URL using 3 layers:
  /// 1) Cached stream_sources.json
  /// 2) Alternative upload in catalog with matching clean title
  /// 3) Live embed/page extraction on-device
  Future<StreamResult?> resolveStreamUrl(Movie movie) async {
    final map = await _ensureStreamSources();
    final embedCode = getEmbedCode(movie);

    // Layer 1: Direct lookup
    final direct = map[movie.id] ?? map[movie.slug] ?? map[embedCode];
    if (isValidVideoStream(direct)) {
      return StreamResult(url: direct!);
    }

    // Layer 2: Alternative upload with matching clean title
    final b = _bundle;
    if (b != null && map.isNotEmpty) {
      final cleanCurrent = getCleanTitle(movie).toLowerCase().trim();
      if (cleanCurrent.length >= 4) {
        for (final candidate in b.allContent) {
          if (candidate.id == movie.id) continue;
          final candClean = getCleanTitle(candidate).toLowerCase().trim();
          if (candClean == cleanCurrent ||
              candClean.contains(cleanCurrent) ||
              cleanCurrent.contains(candClean)) {
            final altUrl = map[candidate.id] ??
                map[candidate.slug] ??
                map[getEmbedCode(candidate)];
            if (isValidVideoStream(altUrl)) {
              return StreamResult(
                url: altUrl!,
                isAlternative: true,
                altTitle: candidate.title,
              );
            }
          }
        }
      }
    }

    // Layer 3: Live scraping fallback
    final headers = {
      'User-Agent': _userAgent,
      'Referer': 'https://www.dubbindo.site/',
    };
    if (embedCode.isNotEmpty) {
      try {
        final res = await http
            .get(Uri.parse('https://www.dubbindo.site/embed/$embedCode'), headers: headers)
            .timeout(const Duration(seconds: 12));
        if (res.statusCode == 200) {
          final found = _extractStreamsFromHtml(res.body);
          if (found.isNotEmpty) {
            return StreamResult(url: found.first);
          }
        }
      } catch (_) {}
    }

    if (movie.url.startsWith('http')) {
      try {
        final res = await http
            .get(Uri.parse(movie.url), headers: headers)
            .timeout(const Duration(seconds: 12));
        if (res.statusCode == 200) {
          final found = _extractStreamsFromHtml(res.body);
          if (found.isNotEmpty) {
            return StreamResult(url: found.first);
          }
        }
      } catch (_) {}
    }

    return null;
  }
}
