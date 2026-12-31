import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/sermon.dart';

Map<String, dynamic> item(String id, int episode) => {
  'id': id,
  'title': 'Kipindi $episode',
  'series': {'id': 'series', 'title': 'Mfululizo'},
  'episode_number': episode,
  'duration_seconds': 624,
  'scriptures': ['1 Samweli 15:13–23'],
  'comments_enabled': true,
};

void main() {
  const first = '00000000-0000-0000-0000-000000000001';
  const second = '00000000-0000-0000-0000-000000000002';

  test('next episode is decoded from real catalog detail', () {
    final sermon = Sermon.fromJson({
      ...item(first, 1),
      'next_episode': item(second, 2),
    });
    expect(sermon.nextEpisode?.id, second);
    expect(sermon.displayEpisodeLabel, 'Mfululizo · Sehemu ya 1');
    expect(sermon.nextEpisode?.durationLabel, '10:24');
    expect(sermon.nextEpisode?.nextEpisode, isNull);
  });

  test('existing API without next episode stays compatible', () {
    expect(Sermon.fromJson(item(first, 1)).nextEpisode, isNull);
    expect(Sermon.fromJson({...item(first, 1), 'next_episode': null}).nextEpisode, isNull);
  });
}
