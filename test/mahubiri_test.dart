import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/sermon.dart';
import 'package:jifunzebiblia/services/mahubiri_api.dart';

const id = '26b06c3e-d3e3-403a-99a5-73d2b9e75709';
const payload = <String, dynamic>{
  'id': id,
  'title': 'Utamhuzunikia Sauli hata lini?',
  'description': 'Maelezo',
  'preacher': 'Jifunze Biblia',
  'series': {'id': 'series-1', 'title': 'Mfalme Daudi'},
  'episode_number': 1,
  'scriptures': ['1 Samweli 16:1'],
  'duration_seconds': 543,
  'thumbnail_url': 'http://irrelevant.invalid/image',
  'comments_enabled': true,
  'playback_url': 'http://irrelevant.invalid/video',
};

void main() {
  test('Reads server model and formats duration', () {
    final sermon = Sermon.fromJson(payload);
    expect(sermon.durationLabel, '9:03');
    expect(sermon.episodeLabel, 'Mfalme Daudi · Kipindi 1');
    expect(sermon.hasThumbnail, isTrue);
    expect(sermon.scriptures, ['1 Samweli 16:1']);
  });

  test('Allows standalone sermons and missing cover', () {
    final sermon = Sermon.fromJson({...payload, 'series': null,
      'episode_number': null, 'thumbnail_url': null});
    expect(sermon.episodeLabel, isEmpty);
    expect(sermon.hasThumbnail, isFalse);
  });

  test('Rejects invalid id and duration', () {
    expect(() => Sermon.fromJson({...payload, 'id': '../admin'}), throwsFormatException);
    expect(() => Sermon.fromJson({...payload, 'duration_seconds': 0}), throwsFormatException);
  });

  test('Understands DRF pagination', () {
    expect(SermonPage.fromJson({'results': [payload], 'next': 'next'}).hasMore, isTrue);
    expect(SermonPage.fromJson({'results': [], 'next': null}).items, isEmpty);
  });

  test('Parses chapter/verse with numbered book and range', () {
    final ref = SermonScripture.tryParse('1 Samweli 16:1–3')!;
    expect(ref.book, '1 Samweli');
    expect(ref.chapter, 16);
    expect(ref.verse, 1);
    expect(SermonScripture.tryParse('Zaburi 0:1'), isNull);
    expect(SermonScripture.tryParse('invalid'), isNull);
  });

  test('Unconfigured API fails cleanly', () async {
    final api = MahubiriApi(baseUrl: '');
    await expectLater(api.catalog(), throwsA(isA<MahubiriException>()));
  });

  test('Uses configured origin and server contract, not response URL', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final base = 'http://127.0.0.1:${server.port}';
    final api = MahubiriApi(baseUrl: base);
    final requests = <Uri>[];
    server.listen((request) async {
      requests.add(request.uri);
      final path = request.uri.path;
      final response = request.response;
      response.headers.contentType = ContentType.json;
      if (path.endsWith('/playback/')) {
        response.write(jsonEncode({'hls_url': 'https://customer-test.cloudflarestream.com/token/manifest/video.m3u8'}));
      } else if (path.endsWith('/$id/')) {
        response.write(jsonEncode(payload));
      } else if (path.endsWith('/sermons/')) {
        response.write(jsonEncode({'results': [payload], 'next': null}));
      } else {
        response.statusCode = 404;
        response.write('{}');
      }
      await response.close();
    });
    try {
      final page = await api.catalog(query: '1 Samweli 16:1', page: 2);
      expect(requests.first.queryParameters, {'page': '2', 'q': '1 Samweli 16:1'});
      expect((await api.latestSermon())?.id, id);
      expect(requests.last.queryParameters, {'page': '1', 'page_size': '1'});
      expect(api.thumbnailUri(page.items.single).toString(), '$base/api/v1/mahubiri/sermons/$id/thumbnail/');
      expect((await api.detail(id)).id, id);
      expect((await api.playback(id)).scheme, 'https');
      await expectLater(api.detail('missing'), throwsA(isA<MahubiriException>()));
    } finally {
      await server.close(force: true);
    }
  });
}
