import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/services/mahubiri_push_service.dart';

void main() {
  const id = 'ABCDEF12-1234-1234-1234-123456789ABC';
  test('Public notification opens only a validated sermon UUID', () {
    expect(
      MahubiriPushService.sermonIdFromData({
        'type': 'mahubiri_sermon',
        'sermon_id': id,
      }),
      id.toLowerCase(),
    );
  });

  test('Unrelated or invalid payloads cannot initiate navigation', () {
    for (final data in <Map<String, dynamic>>[
      {'type': 'other', 'sermon_id': id},
      {'type': 'mahubiri_sermon', 'sermon_id': '../accounts/'},
      {'type': 'mahubiri_sermon', 'sermon_id': 123},
      {'type': 'mahubiri_sermon'},
      {},
    ]) {
      expect(MahubiriPushService.sermonIdFromData(data), isNull);
    }
  });

  test('Cold-start notification waits until HomeScreen is ready', () {
    final opened = <String>[];
    MahubiriPushService.onOpen = opened.add;
    MahubiriPushService.openSermon(id);
    expect(opened, isEmpty);
    MahubiriPushService.homeReady();
    expect(opened, [id.toLowerCase()]);
    MahubiriPushService.homeReady();
    expect(opened, hasLength(1));
    MahubiriPushService.onOpen = null;
  });
}
