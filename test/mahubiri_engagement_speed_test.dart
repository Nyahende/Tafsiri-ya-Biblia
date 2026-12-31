import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/sermon.dart';
import 'package:jifunzebiblia/screens/sermon_engagement_panel.dart';
import 'package:jifunzebiblia/services/mahubiri_account_service.dart';
import 'package:jifunzebiblia/services/mahubiri_engagement_batch.dart';

const firstId = '00000000-0000-4000-8000-000000000001';
const secondId = '00000000-0000-4000-8000-000000000002';

Sermon preview(String id, int likes, int comments) => Sermon(
  id: id,
  title: 'Episode',
  description: '',
  preacher: '',
  seriesId: null,
  seriesTitle: null,
  episodeNumber: null,
  scriptures: const [],
  durationSeconds: 600,
  hasThumbnail: false,
  commentsEnabled: true,
  likeCount: likes,
  commentCount: comments,
);

Map<String, dynamic> counts(int likes, int comments) => {
  'like_count': likes,
  'comment_count': comments,
  'liked': false,
  'saved': false,
  'comments_enabled': true,
};

class DelayedGuest extends MahubiriAccountService {
  final requests = <Map<String, String>?>[];
  final reply = Completer<Map<String, dynamic>>();

  @override
  Future<void> restore() async {}

  @override
  Future<Map<String, dynamic>> publicRequest(
    String path, {
    Map<String, String>? query,
  }) {
    expect(path, '/api/v1/mahubiri/engagement/batch/');
    requests.add(query);
    return reply.future;
  }
}

void main() {
  test('catalog counts survive local preview serialization', () {
    final saved = Sermon.fromJson(preview(firstId, 18, 7).toPreviewJson());
    expect(saved.likeCount, 18);
    expect(saved.commentCount, 7);
    final old = saved.toPreviewJson()
      ..remove('like_count')
      ..remove('comment_count');
    expect(Sermon.fromJson(old).likeCount, isNull);
  });

  test('adjacent engagement reads make a single batch request', () async {
    final service = DelayedGuest();
    final first = MahubiriEngagementBatch.read(service, firstId);
    final second = MahubiriEngagementBatch.read(service, secondId);
    // Complete before/after the timer: both paths remain non-blocking.
    service.reply.complete({
      'results': {firstId: counts(18, 7), secondId: counts(9, 1)},
    });
    final results = await Future.wait([first, second]);
    expect(service.requests, hasLength(1));
    expect(service.requests.single!['ids'], '$firstId,$secondId');
    expect(results.first['like_count'], 18);
    expect(results.last['comment_count'], 1);
  });

  testWidgets('counts display before the network responds', (tester) async {
    final service = DelayedGuest();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SermonEngagementPanel(
            sermon: preview(firstId, 18, 7),
            feed: true,
            accountService: service,
            onNavigate: () async {},
          ),
        ),
      ),
    );
    expect(find.text('18'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 40));
    expect(service.requests, hasLength(1));
    service.reply.complete({
      'results': {firstId: counts(19, 8)},
    });
    await tester.pumpAndSettle();
    expect(find.text('19'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
  });
}
