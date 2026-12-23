import 'dart:convert';
import '../models/movie.dart';

class SeriesInfo {
  final String seriesName;
  final int season;
  final int episode;
  final String epTitle;

  const SeriesInfo({
    required this.seriesName,
    required this.season,
    required this.episode,
    required this.epTitle,
  });
}

final _zeroWidthRe = RegExp(r'[\u200B-\u200D\uFEFF\u2060]');
final _techTagsRe = RegExp(
  r'\b(1080p|720p|480p|360p|hd|web-dl|hdwebdl|bluray|blu\s*ray|remastered|end|final|on|full\s*movie)\b',
  caseSensitive: false,
);
final _dubTagsRe = RegExp(
  r'\b(dub\s*indo|dubbing\s*indonesia|indo\s*dub|dub\s*malay|sub\s*indo|dub\s*indonesia|bahasa\s*indonesia|dubb\s*indonesia)\b',
  caseSensitive: false,
);
final _seasonWordRe = RegExp(r'\b(season\s*\d+|musim\s*\d+)\b', caseSensitive: false);
final _yearParensRe = RegExp(r'(\(\s*\d{4}\s*\)|\[\s*\d{4}\s*\])');
final _bracketsRe = RegExp(r'(\[.*?\]|\(.*?\))');
final _trimEndRe = RegExp(r'[-_–—:.,\s]+$');
final _trimStartRe = RegExp(r'^[-_–—:.,\s]+');
final _multiSpaceRe = RegExp(r'\s+');

final _patA = RegExp(r'^(.*?)\s*\[?[sS](\d+)\s*[eE](\d+)\]?(.*)$');
final _patB = RegExp(
  r'^(.*?)\s*(?:Season|Musim)\s*(\d+).*?(?:Episode|Eps|Ep)\.?\s*(\d+)(.*)$',
  caseSensitive: false,
);
final _patC = RegExp(
  r'^(.*?)\s*(?:Episode|Eps|Ep)\.?\s*(\d+).*?(?:Season|Musim)\s*(\d+)(.*)$',
  caseSensitive: false,
);
final _patD = RegExp(
  r'^(.*?)\s*(?:Season|Musim)\s*(\d+)\s*[-–:]\s*(\d+)(.*)$',
  caseSensitive: false,
);
final _patE = RegExp(
  r'^(.*?)(?:\s+(?:dub\s*indo|dubbing\s*indonesia))?\s+(?:Episode|Eps|Ep)\.?\s*(\d+)(.*)$',
  caseSensitive: false,
);
final _patF = RegExp(
  r'^(.*?)\s+(?:Episode|Eps|Ep)\.?\s*[-–:]\s*(.+)$',
  caseSensitive: false,
);
final _patG = RegExp(r'^(.*?)\s*[-–]\s*(\d+)(.*)$');
final _yearStartRe = RegExp(r'^(19|20)\d{2}');
final _shortNoiseRe = RegExp(
  r'\b(trailer|teaser|clip|cuplikan|parodi|skit|short)\b',
  caseSensitive: false,
);

const _animeKeywords = [
  'anime', 'aikatsu', 'naruto', 'boruto', 'one piece', 'dragon ball', 'doraemon',
  'shinchan', 'crayon shin', 'bleach', 'jujutsu', 'demon slayer', 'kimetsu',
  'attack on titan', 'shingeki', 'detective conan', 'conan', 'pokemon', 'pokémon',
  'digimon', 'black clover', 'haikyuu', 'my hero academia', 'boku no hero',
  'tokyo ghoul', 'hunter x hunter', 'hunterxhunter', 'chainsaw man', 'solo leveling',
  'inuyasha', 'fairy tail', 'death note', 'spy x family', 'sailor moon', 'gundam',
  'captain tsubasa', 'tsubasa', 'slam dunk', 'one punch man', 'sword art online',
  'tokyo revengers', 'danmachi', 'overlord', 're:zero', 'yu-gi-oh', 'yugioh',
  'beyblade', 'inazuma', 'kuroko', 'blue lock', 'kaiju no', 'oshi no ko',
  'dr. stone', 'dr stone', 'vinland', 'mashle', 'frieren', 'dungeon meshi',
  'shangri-la', 'wind breaker', 'isekai', 'mecha', 'otaku', 'keroro', 'zenki',
];

const _indoLocalKeywords = [
  'sengkolo', 'tuhan, benarkah', 'kuntilanak', 'reuni z', 'lawang sewu',
  'modal nekad', 'jomblo (2006)', 'tentang dia', 'bulan terbelah', 'cewek gue katrok',
  'pamali', 'ftv sctv', 'bioskop indonesia', 'special dokumenter', 'al-bahjah',
  'film indonesia', 'sinetron', 'ftv', 'film nasional',
];

const _indoLocalUploaders = {
  'senada', 'fachrya895', 'theodorus fabian lunel', 'lukipurwanto',
  'joharman hutabalian', 'dimas 227',
};

const _indianKeywords = [
  'india', 'indian', 'bollywood', 'hindi', 'tamil', 'telugu', 'malayalam',
  'punjabi', 'kollywood', 'tollywood', 'krishna', 'krisna', 'little krishna',
  'little krisna', 'radha', 'mahabharata', 'ramayana', 'shiva', 'bheem',
  'chhota bheem', 'motu patlu', 'grand masti', 'krrish', 'dhoom',
  'shah rukh', 'shahrukh', 'salman khan', 'aamir khan', 'deepika',
  'ranbir', 'katrina kaif', 'kareena', 'akshay kumar', 'hrithik',
  'amitabh bachchan', 'baahubali', 'dangal', 'pushpa', 'kgf', 'pathaan',
  'jawan', 'chennai express', 'kuch kuch', 'kabhi khushi',
];

const _drakorKeywords = [
  'korean', 'korea', 'drakor', 'k-drama', 'kdrama', 'seoul', 'busan', 'gangnam',
  'joseon', 'squid game', 'all of us are dead', 'sweet home', 'kingdom',
  'vincenzo', 'goblin', 'crash landing', 'itaewon', 'start-up', 'penthouse',
  'my demon', 'queen of tears', 'marry my husband', 'moving', 'the glory',
  'descendants of the sun', 'alchemy of souls', 'weak hero', 'bloodhounds',
  'parasyte', 'train to busan', 'parasite', 'exhuma', 'the roundup',
  'happiness', 'true beauty', 'business proposal', 'hometown cha',
  'twenty five twenty one', 'extraordinary attorney', 'my name', 'dp ',
  'money heist korea', 'hellbound', 'gyeongseong', 'a shop for killers',
  'signal', 'taxi driver', 'hospital playlist', 'reply 1988', 'mr. sunshine',
  'hotel del luna', 'itaewon class', 'what\'s wrong with secretary',
  'vagabond', 'w two worlds', 'pinocchio', 'descendants', 'boy over flowers',
  'boys over flowers', 'heirs', 'the heirs', 'legend of the blue sea',
  'strong woman', 'weightlifting fairy', 'tale of the nine', 'mouse',
  'flower of evil', 'big mouth', 'reborn rich', 'dr. romantic', 'doctors',
  'goblin', 'moon lovers', 'scarlet heart', 'mr. queen', 'juvenile justice',
  'little women', 'under the queen', 'celebrity', 'mask girl', 'd.p.',
  'worst of evil', 'vigilante', 'daily dose of sunshine', 'song of the bandits',
  'my lovely liar', 'twinkling watermelon', 'lovely runner', 'knight flower',
  'flex x cop', 'wonderful world', 'the uncanny counter', 'move to heaven',
  'our beloved summer', 'my liberation notes', 'twenty-five', 'juvenile',
  'emergency declaration', 'concrete utopia', 'peninsula', 'the wailing',
  'oldboy', 'the host', 'forgotten', 'midnight runners', 'extreme job',
  'along with the gods', 'witch part', 'the witch', 'kill boksoon',
  'ballerina', 'badland hunters', 'officer black belt', 'uprising',
  'my name is loh kiwan', 'wonderland', 'love next door', 'mr. plankton',
  'when the phone rings', 'trauma code', 'study group', 'karma',
  'when life gives you tangerines', 'mercy for none', 'trigger',
  'bon appetit', 'tempest', 'korea\'s', 'koran', 'drakorindo',
];

const _drakorExcludeKeywords = [
  'drama korea', 'cinta tak seindah', 'film indonesia',
];

String cleanSeriesName(String name) {
  if (name.isEmpty) return '';
  var c = name.replaceAll(_zeroWidthRe, '');
  c = c.replaceAll(_techTagsRe, '');
  c = c.replaceAll(_dubTagsRe, '');
  c = c.replaceAll(_seasonWordRe, '');
  c = c.replaceAll(_yearParensRe, '');
  c = c.replaceAll(_bracketsRe, '');
  c = c.replaceAll(_trimEndRe, '');
  c = c.replaceAll(_trimStartRe, '');
  c = c.replaceAll(_multiSpaceRe, ' ').trim();
  return c;
}

SeriesInfo? extractSeriesInfo(String rawTitle) {
  if (rawTitle.isEmpty) return null;
  final t = rawTitle.replaceAll(_zeroWidthRe, '').trim();

  var m = _patA.firstMatch(t);
  if (m != null) {
    return SeriesInfo(
      seriesName: cleanSeriesName(m.group(1) ?? ''),
      season: int.tryParse(m.group(2) ?? '1') ?? 1,
      episode: int.tryParse(m.group(3) ?? '0') ?? 0,
      epTitle: (m.group(4) ?? '').trim(),
    );
  }

  m = _patB.firstMatch(t);
  if (m != null) {
    return SeriesInfo(
      seriesName: cleanSeriesName(m.group(1) ?? ''),
      season: int.tryParse(m.group(2) ?? '1') ?? 1,
      episode: int.tryParse(m.group(3) ?? '0') ?? 0,
      epTitle: (m.group(4) ?? '').trim(),
    );
  }

  m = _patC.firstMatch(t);
  if (m != null) {
    return SeriesInfo(
      seriesName: cleanSeriesName(m.group(1) ?? ''),
      season: int.tryParse(m.group(3) ?? '1') ?? 1,
      episode: int.tryParse(m.group(2) ?? '0') ?? 0,
      epTitle: (m.group(4) ?? '').trim(),
    );
  }

  m = _patD.firstMatch(t);
  if (m != null) {
    return SeriesInfo(
      seriesName: cleanSeriesName(m.group(1) ?? ''),
      season: int.tryParse(m.group(2) ?? '1') ?? 1,
      episode: int.tryParse(m.group(3) ?? '0') ?? 0,
      epTitle: (m.group(4) ?? '').trim(),
    );
  }

  m = _patE.firstMatch(t);
  if (m != null) {
    return SeriesInfo(
      seriesName: cleanSeriesName(m.group(1) ?? ''),
      season: 1,
      episode: int.tryParse(m.group(2) ?? '0') ?? 0,
      epTitle: (m.group(3) ?? '').trim(),
    );
  }

  m = _patF.firstMatch(t);
  if (m != null) {
    final epPart = (m.group(2) ?? '')
        .replaceAll(_dubTagsRe, '')
        .replaceAll(_techTagsRe, '')
        .replaceAll(_trimEndRe, '')
        .trim();
    return SeriesInfo(
      seriesName: cleanSeriesName(m.group(1) ?? ''),
      season: 1,
      episode: 0,
      epTitle: epPart,
    );
  }

  m = _patG.firstMatch(t);
  if (m != null) {
    final numStr = m.group(2) ?? '';
    if (!_yearStartRe.hasMatch(numStr)) {
      return SeriesInfo(
        seriesName: cleanSeriesName(m.group(1) ?? ''),
        season: 1,
        episode: int.tryParse(numStr) ?? 0,
        epTitle: (m.group(3) ?? '').trim(),
      );
    }
  }

  final lower = t.toLowerCase();
  if (lower.startsWith('spongebob')) {
    return SeriesInfo(
      seriesName: 'SpongeBob SquarePants',
      season: 1,
      episode: 0,
      epTitle: t.replaceAll(_dubTagsRe, '').trim(),
    );
  }
  if (RegExp(r'^marvel\s*ultimate\s*spider[\s-]*man', caseSensitive: false).hasMatch(t)) {
    return SeriesInfo(
      seriesName: 'Marvel Ultimate Spider-Man',
      season: 1,
      episode: 0,
      epTitle: t,
    );
  }

  return null;
}

String normalizeSeriesKey(String name) {
  if (name.isEmpty) return '';
  var c = name.toLowerCase().replaceAll(_zeroWidthRe, '').trim();
  c = c.replaceFirst(RegExp(r'^(?:nonton|download)\s+'), '');

  if (c.contains('spongebob')) return 'spongebob squarepants';
  if (RegExp(r'ultimate\s*spider').hasMatch(c)) return 'marvel ultimate spider man';
  if (c.contains('avatar') && c.contains('aang')) return 'avatar the legend of aang';
  if (c.contains('avatar') && c.contains('last airbender')) return 'avatar the last airbender';
  if (c.contains('penguins') && c.contains('madagascar')) return 'the penguins of madagascar';
  if (c.contains('bubblegem')) return 'rainbow bubblegem';
  if (c.contains('marine book')) return 'marine book';

  c = c.replaceAll(_dubTagsRe, '');
  c = c.replaceAll(_techTagsRe, '');
  c = c.replaceAll(RegExp(r'\b(season|musim)\b'), '');
  c = c.replaceAll(_bracketsRe, '');
  c = c.replaceAll(RegExp(r'[-_–—:.,]+'), ' ');
  c = c.replaceAll(_multiSpaceRe, ' ').trim();
  return c;
}

int parseDurationToSeconds(String durationStr) {
  if (durationStr.trim().isEmpty) return 0;
  final parts = durationStr.trim().split(':').map((p) => int.tryParse(p)).toList();
  if (parts.any((p) => p == null)) return 0;
  if (parts.length == 3) return parts[0]! * 3600 + parts[1]! * 60 + parts[2]!;
  if (parts.length == 2) return parts[0]! * 60 + parts[1]!;
  return parts.first ?? 0;
}

bool isAllowedInLatest(Movie movie) {
  final title = movie.title.toLowerCase();
  final desc = movie.description.toLowerCase();
  final cat = movie.category.toLowerCase();
  final tags = movie.tags.map((e) => e.toLowerCase()).join(' ');
  final uploader = movie.uploader.toLowerCase();

  final seconds = parseDurationToSeconds(movie.duration);
  if (seconds > 0 && seconds < 600) return false;
  if (_shortNoiseRe.hasMatch(title)) return false;

  if (cat.contains('anime') || tags.contains('anime')) return false;
  for (final k in _animeKeywords) {
    if (title.contains(k) || tags.contains(k) || desc.contains(k)) return false;
  }

  final isIndoLocal = _indoLocalKeywords.any((k) => title.contains(k) || tags.contains(k)) ||
      _indoLocalUploaders.contains(uploader);
  if (isIndoLocal) {
    final isNetflix = title.contains('netflix') ||
        desc.contains('netflix') ||
        tags.contains('netflix') ||
        cat.contains('netflix');
    if (!isNetflix) return false;
  }

  if (cat.contains('india') ||
      tags.contains('india') ||
      cat.contains('bollywood') ||
      tags.contains('bollywood')) {
    return false;
  }
  for (final k in _indianKeywords) {
    if (title.contains(k) || tags.contains(k) || desc.contains(k)) return false;
  }

  return true;
}

bool isKoreanContent(Movie movie) {
  final title = movie.title.toLowerCase();
  final desc = movie.description.toLowerCase();
  final tags = movie.tags.map((e) => e.toLowerCase()).join(' ');
  final haystack = '$title $tags $desc';

  if (_drakorExcludeKeywords.any((k) => title.contains(k))) {
    return false;
  }
  if (tags.contains('korea') || tags.contains('drakor') || tags.contains('korean')) {
    return true;
  }
  return _drakorKeywords.any((k) => haystack.contains(k));
}

String getCleanTitle(Movie movie) {
  final info = extractSeriesInfo(movie.title);
  if (info != null && info.seriesName.length > 2) {
    var name = info.seriesName
        .replaceAll(_dubTagsRe, '')
        .replaceAll(_bracketsRe, '')
        .replaceAll(_trimEndRe, '')
        .replaceAll(_trimStartRe, '')
        .replaceAll(_multiSpaceRe, ' ')
        .trim();
    if (name.length > 2) return name;
  }

  var t = movie.title
      .replaceAll(_zeroWidthRe, '')
      .replaceAll(_techTagsRe, '')
      .replaceAll(_dubTagsRe, '')
      .replaceAll(_bracketsRe, '')
      .replaceAll(_trimEndRe, '')
      .replaceAll(_trimStartRe, '')
      .replaceAll(_multiSpaceRe, ' ')
      .trim();
  return t.isNotEmpty ? t : movie.title;
}

String getEmbedCode(Movie movie) {
  if (movie.slug.isNotEmpty) {
    final parts = movie.slug.split('_');
    if (parts.length > 1 && parts.last.trim().length >= 6) {
      return parts.last.trim();
    }
  }
  if (movie.url.isNotEmpty) {
    final cleanUrl = movie.url.replaceAll('.html', '').split('?').first;
    final parts = cleanUrl.split('_');
    if (parts.length > 1 && parts.last.trim().length >= 6) {
      return parts.last.trim();
    }
  }
  return movie.id.trim();
}

bool isValidVideoStream(String? url) {
  if (url == null || url.isEmpty) return false;
  final l = url.toLowerCase();
  if (l.contains('.png') ||
      l.contains('.jpg') ||
      l.contains('.jpeg') ||
      l.contains('.gif') ||
      l.contains('.svg') ||
      l.contains('.webp') ||
      l.contains('logo-light') ||
      l.contains('/logo')) {
    return false;
  }
  return l.contains('.mp4') ||
      l.contains('driveduo') ||
      l.contains('uvideoweb') ||
      l.contains('.m3u8') ||
      l.contains('stream.dubbindo.site');
}

List<Movie> _decodeMovieList(String? rawJson) {
  if (rawJson == null || rawJson.trim().isEmpty) return const [];
  try {
    final decoded = jsonDecode(rawJson);
    final List<dynamic> list;
    if (decoded is List) {
      list = decoded;
    } else if (decoded is Map && decoded['data'] is List) {
      list = decoded['data'] as List<dynamic>;
    } else {
      return const [];
    }
    return list
        .whereType<Map>()
        .map((m) => Movie.fromJson(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  } catch (_) {
    return const [];
  }
}

List<Movie> _groupSeriesInList(
  List<Movie> input,
  Map<String, List<EpisodeItem>> seriesMap,
  Map<String, String> movieToSeriesKey,
) {
  if (input.isEmpty) return const [];
  final seenSeries = <String>{};
  final seenIds = <String>{};
  final result = <Movie>[];

  for (final movie in input) {
    String? key = movieToSeriesKey[movie.id] ?? movieToSeriesKey[movie.slug];
    if (key == null) {
      final info = extractSeriesInfo(movie.title);
      if (info != null) {
        final k = normalizeSeriesKey(info.seriesName);
        if (seriesMap.containsKey(k)) key = k;
      }
    }

    final eps = key != null ? seriesMap[key] : null;
    if (key != null && eps != null && eps.length >= 2) {
      if (seenSeries.add(key)) {
        final ep1 = eps.firstWhere(
          (e) => e.episode == 1,
          orElse: () => eps.first,
        );
        if (seenIds.add(ep1.movie.uniqueKey)) {
          result.add(ep1.movie);
        }
      }
    } else {
      if (seenIds.add(movie.uniqueKey)) {
        result.add(movie);
      }
    }
  }
  return result;
}

/// Top-level function for Isolate parsing so UI thread stays 60/120fps.
CatalogBundle parseCatalogInIsolate(Map<String, String> rawJsons) {
  final allRaw = _decodeMovieList(rawJsons['all_content.json']);
  final latestRaw = _decodeMovieList(rawJsons['latest.json']);
  final trendingRaw = _decodeMovieList(rawJsons['trending.json']);
  final popularRaw = _decodeMovieList(rawJsons['popular.json']);
  final boxOfficeRaw = _decodeMovieList(rawJsons['boxoffice.json']);
  final netflixRaw = _decodeMovieList(rawJsons['netflix.json']);
  final disneyRaw = _decodeMovieList(rawJsons['disney.json']);
  final seriesRaw = _decodeMovieList(rawJsons['series.json']);
  final moviesRaw = _decodeMovieList(rawJsons['movies.json']);

  String updatedAt = '';
  int totalStreamSources = 0;
  final metaStr = rawJsons['metadata.json'];
  if (metaStr != null && metaStr.isNotEmpty) {
    try {
      final meta = jsonDecode(metaStr);
      if (meta is Map) {
        updatedAt = (meta['updated_at'] ?? '').toString();
        final stats = meta['stats'];
        if (stats is Map) {
          totalStreamSources = (stats['total_stream_sources'] as num?)?.toInt() ?? 0;
        }
      }
    } catch (_) {}
  }

  // Index series across all_content & latest
  final tempMap = <String, List<EpisodeItem>>{};
  void addToTemp(Movie movie) {
    if (movie.title.isEmpty) return;
    final info = extractSeriesInfo(movie.title);
    if (info == null) return;
    final key = normalizeSeriesKey(info.seriesName);
    if (key.length < 3) return;
    final list = tempMap.putIfAbsent(key, () => []);
    final exists = list.any(
      (e) =>
          (movie.id.isNotEmpty && e.movie.id == movie.id) ||
          (movie.slug.isNotEmpty && e.movie.slug == movie.slug),
    );
    if (!exists) {
      final label = info.episode > 0
          ? 'Eps ${info.episode}'
          : (info.epTitle.isNotEmpty ? 'Eps: ${info.epTitle}' : 'Eps');
      list.add(
        EpisodeItem(
          movie: movie,
          season: info.season,
          episode: info.episode,
          label: label,
        ),
      );
    }
  }

  for (final m in allRaw) {
    addToTemp(m);
  }
  for (final m in latestRaw) {
    addToTemp(m);
  }

  final seriesMap = <String, List<EpisodeItem>>{};
  final movieToSeriesKey = <String, String>{};
  for (final entry in tempMap.entries) {
    final eps = entry.value;
    if (eps.length >= 2) {
      eps.sort((a, b) {
        if (a.season != b.season) return a.season.compareTo(b.season);
        if (a.episode > 0 && b.episode > 0) return a.episode.compareTo(b.episode);
        return a.label.compareTo(b.label);
      });
      seriesMap[entry.key] = eps;
      for (final ep in eps) {
        if (ep.movie.id.isNotEmpty) movieToSeriesKey[ep.movie.id] = entry.key;
        if (ep.movie.slug.isNotEmpty) movieToSeriesKey[ep.movie.slug] = entry.key;
      }
    }
  }

  final latestFiltered = latestRaw.where(isAllowedInLatest).toList(growable: false);
  final latestGrouped = _groupSeriesInList(latestFiltered, seriesMap, movieToSeriesKey);
  final popularGrouped = _groupSeriesInList(popularRaw, seriesMap, movieToSeriesKey);
  final boxOfficeGrouped = _groupSeriesInList(boxOfficeRaw, seriesMap, movieToSeriesKey);
  final netflixGrouped = _groupSeriesInList(netflixRaw, seriesMap, movieToSeriesKey);
  final disneyGrouped = _groupSeriesInList(disneyRaw, seriesMap, movieToSeriesKey);
  final seriesGrouped = _groupSeriesInList(seriesRaw, seriesMap, movieToSeriesKey);
  final moviesGrouped = _groupSeriesInList(moviesRaw, seriesMap, movieToSeriesKey);

  // Trending dinamis: gabungkan trending.json dengan item terbaru/populer jika < 15
  final trendingCombined = <Movie>[
    ..._groupSeriesInList(
      trendingRaw.where(isAllowedInLatest).toList(growable: false),
      seriesMap,
      movieToSeriesKey,
    ),
  ];
  if (trendingCombined.length < 15) {
    final existingKeys = trendingCombined.map((e) => e.uniqueKey).toSet();
    final recentPool = <Movie>[...latestGrouped.take(12), ...popularGrouped.take(20)];
    recentPool.sort((a, b) => b.views.compareTo(a.views));
    for (final m in recentPool) {
      if (existingKeys.add(m.uniqueKey)) {
        trendingCombined.add(m);
        if (trendingCombined.length >= 20) break;
      }
    }
  }

  // Top 10 Populer Hari Ini (unik & punya thumbnail valid)
  final top10 = <Movie>[];
  final top10Keys = <String>{};
  for (final m in [...trendingCombined, ...popularGrouped, ...boxOfficeGrouped]) {
    if (!m.hasValidThumbnail) continue;
    if (top10Keys.add(m.uniqueKey)) {
      top10.add(m);
      if (top10.length >= 10) break;
    }
  }

  // Drakor & Drama Asia dinamis dari gabungan semua katalog
  final drakorCandidates = <Movie>[];
  final drakorSeen = <String>{};
  for (final m in [...latestRaw, ...trendingRaw, ...seriesRaw, ...netflixRaw, ...allRaw]) {
    if (!isAllowedInLatest(m)) continue;
    if (!isKoreanContent(m)) continue;
    if (drakorSeen.add(m.uniqueKey)) {
      drakorCandidates.add(m);
    }
  }
  final drakorGrouped = _groupSeriesInList(drakorCandidates, seriesMap, movieToSeriesKey);
  // Urutkan dinamis berdasarkan skor kebaruan + popularitas views
  final now = DateTime.now();
  double scoreMovie(Movie m) {
    double s = m.views.toDouble();
    final dt = m.scrapedDate;
    if (dt != null) {
      final daysOld = now.difference(dt).inDays.clamp(0, 3650);
      if (daysOld <= 30) {
        s += 50000;
      } else if (daysOld <= 90) {
        s += 25000;
      } else if (daysOld <= 180) {
        s += 10000;
      }
    }
    if (m.hasValidThumbnail) s += 500;
    return s;
  }

  final drakorSorted = [...drakorGrouped]
    ..sort((a, b) => scoreMovie(b).compareTo(scoreMovie(a)));

  return CatalogBundle(
    top10: top10,
    trending: trendingCombined,
    latest: latestGrouped,
    popular: popularGrouped,
    boxOffice: boxOfficeGrouped,
    netflix: netflixGrouped,
    disney: disneyGrouped,
    series: seriesGrouped,
    movies: moviesGrouped,
    drakor: drakorSorted,
    allContent: allRaw,
    seriesMap: seriesMap,
    movieToSeriesKey: movieToSeriesKey,
    updatedAt: updatedAt,
    totalStreamSources: totalStreamSources,
  );
}

Map<String, String> parseStreamSourcesInIsolate(String rawJson) {
  try {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map) return const {};
    final map = <String, String>{};
    decoded.forEach((key, value) {
      String? url;
      if (value is String) {
        url = value;
      } else if (value is Map && value['url'] is String) {
        url = value['url'] as String;
      }
      if (isValidVideoStream(url)) {
        map[key.toString()] = url!;
      }
    });
    return map;
  } catch (_) {
    return const {};
  }
}
