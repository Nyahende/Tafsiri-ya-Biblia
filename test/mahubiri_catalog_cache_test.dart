import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/sermon.dart';
import 'package:jifunzebiblia/models/mahubiri_series.dart';
import 'package:jifunzebiblia/services/mahubiri_catalog_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mahubiri_series_test.dart' show first, david;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('cached public sermon retains preview metadata', () async {
    await MahubiriCatalogCache.write('test:episode', first.toPreviewJson());
    final data = (await MahubiriCatalogCache.read('test:episode'))!;
    final cached = Sermon.fromJson(data);
    expect(cached.title, first.title);
    expect(cached.id, first.id);
    expect(cached.episodeNumber, first.episodeNumber);
    expect(cached.durationSeconds, first.durationSeconds);
    expect(data.containsKey('hls_url'), isFalse);
    expect(data.containsKey('next_episode'), isFalse);
  });

  test('series preview can be restored without a network request', () async {
    await MahubiriCatalogCache.write('test:series', david.toPreviewJson());
    final cached = MahubiriSeries.fromJson(
      (await MahubiriCatalogCache.read('test:series'))!,
    );
    expect(cached.title, david.title);
    expect(cached.episodeCount, david.episodeCount);
    expect(await MahubiriCatalogCache.read('missing'), isNull);
  });

  test('old and corrupt preview data are ignored', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mahubiri_public_preview_v1:bad', 'invalid');
    await prefs.setString(
      'mahubiri_public_preview_v1:old',
      '{"at":"2000-01-01T00:00:00","data":{}}',
    );
    expect(await MahubiriCatalogCache.read('bad'), isNull);
    expect(await MahubiriCatalogCache.read('old'), isNull);
  });
}
