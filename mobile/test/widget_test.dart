import 'package:flutter_test/flutter_test.dart';
import 'package:mcdubindoflix/main.dart';
import 'package:mcdubindoflix/models/movie.dart';
import 'package:mcdubindoflix/services/catalog_parser.dart';

void main() {
  test('extractSeriesInfo parses SxxExx and Episode patterns', () {
    final s1 = extractSeriesInfo('All of Us Are Dead S01E03 Dubbing Indonesia');
    expect(s1, isNotNull);
    expect(s1!.season, 1);
    expect(s1.episode, 3);
    expect(s1.seriesName.toLowerCase(), contains('all of us are dead'));

    final s2 = extractSeriesInfo('Marvel Ultimate Spider-Man Episode 12 Dub Indo');
    expect(s2, isNotNull);
    expect(s2!.episode, 12);
  });

  test('isAllowedInLatest filters out short videos and anime', () {
    const shortClip = Movie(
      id: '1',
      title: 'Action Trailer 2026',
      slug: 'action-trailer',
      url: '',
      thumbnail: '',
      duration: '02:15',
      views: 10,
      description: '',
      category: 'Film Movie',
      timeAgo: '',
      uploader: '',
      scrapedAt: '',
      tags: [],
      isPopular: false,
    );
    const validMovie = Movie(
      id: '2',
      title: 'The Batman (2022) Dubbing Indonesia',
      slug: 'the-batman-2022',
      url: '',
      thumbnail: 'https://example.com/poster.jpg',
      duration: '2:56:00',
      views: 5000,
      description: 'Film Hollywood',
      category: 'Film Movie',
      timeAgo: '',
      uploader: '',
      scrapedAt: '',
      tags: ['Box Office Blockbuster'],
      isPopular: true,
    );

    expect(isAllowedInLatest(shortClip), isFalse);
    expect(isAllowedInLatest(validMovie), isTrue);
  });

  test('isKoreanContent detects K-drama titles accurately', () {
    const drakor = Movie(
      id: '3',
      title: 'Squid Game S02E01 Dubbing Indonesia',
      slug: 'squid-game-s02e01',
      url: '',
      thumbnail: 'https://example.com/sq.jpg',
      duration: '58:00',
      views: 12000,
      description: 'Serial Korea populer',
      category: 'TV Series',
      timeAgo: '',
      uploader: '',
      scrapedAt: '',
      tags: ['Netflix'],
      isPopular: true,
    );
    expect(isKoreanContent(drakor), isTrue);
  });

  testWidgets('McDubindoFlixApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const McDubindoFlixApp());
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Jelajah'), findsOneWidget);
    expect(find.text('Cari'), findsOneWidget);
    expect(find.text('Koleksi'), findsOneWidget);
  });
}
