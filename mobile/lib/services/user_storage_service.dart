import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/movie.dart';

class UserStorageService extends ChangeNotifier {
  UserStorageService._();
  static final UserStorageService instance = UserStorageService._();

  static const String _watchlistKey = 'mcdubindoflix_watchlist_v2';
  static const String _historyKey = 'mcdubindoflix_history_v2';

  SharedPreferences? _prefs;
  List<Movie> _watchlist = [];
  List<WatchHistoryItem> _history = [];

  List<Movie> get watchlist => List.unmodifiable(_watchlist);
  List<WatchHistoryItem> get history => List.unmodifiable(_history);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _loadWatchlist();
    _loadHistory();
    notifyListeners();
  }

  void _loadWatchlist() {
    final raw = _prefs?.getString(_watchlistKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _watchlist = list
          .whereType<Map>()
          .map((e) => Movie.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      _watchlist = [];
    }
  }

  void _loadHistory() {
    final raw = _prefs?.getString(_historyKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _history = list
          .whereType<Map>()
          .map((e) => WatchHistoryItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      _history = [];
    }
  }

  bool isInWatchlist(Movie movie) {
    final key = movie.uniqueKey;
    return _watchlist.any((m) => m.uniqueKey == key || (movie.slug.isNotEmpty && m.slug == movie.slug));
  }

  Future<bool> toggleWatchlist(Movie movie) async {
    final key = movie.uniqueKey;
    final idx = _watchlist.indexWhere(
      (m) => m.uniqueKey == key || (movie.slug.isNotEmpty && m.slug == movie.slug),
    );
    bool added;
    if (idx >= 0) {
      _watchlist.removeAt(idx);
      added = false;
    } else {
      _watchlist.insert(0, movie);
      added = true;
    }
    notifyListeners();
    await _prefs?.setString(
      _watchlistKey,
      jsonEncode(_watchlist.map((e) => e.toJson()).toList()),
    );
    return added;
  }

  WatchHistoryItem? getProgressFor(Movie movie) {
    final key = movie.uniqueKey;
    for (final item in _history) {
      if (item.id == key || (movie.slug.isNotEmpty && item.slug == movie.slug)) {
        return item;
      }
    }
    return null;
  }

  Future<void> saveProgress({
    required Movie movie,
    required String cleanTitle,
    String episodeLabel = '',
    required int currentTimeSec,
    required int durationSec,
  }) async {
    if (currentTimeSec < 2) return;
    final key = movie.uniqueKey;
    final percent = durationSec > 0
        ? ((currentTimeSec / durationSec) * 100).round().clamp(0, 100)
        : 0;

    _history.removeWhere(
      (item) => item.id == key || (movie.slug.isNotEmpty && item.slug == movie.slug),
    );
    _history.insert(
      0,
      WatchHistoryItem(
        id: key,
        slug: movie.slug,
        movie: movie,
        cleanTitle: cleanTitle,
        episodeLabel: episodeLabel,
        currentTimeSec: currentTimeSec,
        durationSec: durationSec,
        percent: percent,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    if (_history.length > 30) {
      _history = _history.sublist(0, 30);
    }
    notifyListeners();
    await _prefs?.setString(
      _historyKey,
      jsonEncode(_history.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> removeHistory(String idOrSlug) async {
    _history.removeWhere((item) => item.id == idOrSlug || item.slug == idOrSlug);
    notifyListeners();
    await _prefs?.setString(
      _historyKey,
      jsonEncode(_history.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearHistory() async {
    _history.clear();
    notifyListeners();
    await _prefs?.remove(_historyKey);
  }
}
