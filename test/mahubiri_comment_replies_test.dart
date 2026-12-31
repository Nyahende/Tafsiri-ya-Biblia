import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/mahubiri_account.dart';
import 'package:jifunzebiblia/models/sermon.dart';
import 'package:jifunzebiblia/screens/mahubiri_comments_screen.dart';
import 'package:jifunzebiblia/services/mahubiri_account_service.dart';

const sermon = Sermon(
  id: '00000000-0000-4000-8000-000000000001',
  title: 'Kipindi cha kwanza',
  description: '',
  preacher: '',
  seriesId: null,
  seriesTitle: null,
  episodeNumber: 1,
  scriptures: [],
  durationSeconds: 600,
  hasThumbnail: false,
  commentsEnabled: true,
);

class ReplyService extends MahubiriAccountService {
  final pending = Completer<Map<String, dynamic>>();
  Map<String, dynamic>? posted;
  @override
  MahubiriAccount get user => const MahubiriAccount(
    registrationConfirmed: true,
    id: 1,
    email: 'test@example.com',
    fullName: 'Mike',
    isOfficial: true,
  );
  @override
  Future<void> restore() async {}
  @override
  Future<Map<String, dynamic>> privateRequest(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? query,
  }) async {
    if (method == 'GET') {
      final replies = query?['parent_id'] != null;
      return {
        'count': replies ? 0 : 1,
        'comment_count': 1,
        'next': null,
        'results': replies
            ? []
            : [
                {
                  'id': 'root-1',
                  'author': 'Asha',
                  'body': 'Asante kwa mahubiri',
                  'is_official': false,
                  'mine': false,
                  'reply_count': 0,
                  'parent_id': null,
                  'status': 'approved',
                },
              ],
      };
    }
    if (method == 'POST') {
      posted = data;
      return pending.future;
    }
    throw StateError('Unexpected request');
  }
}

void main() {
  testWidgets('Official reply appears under the comment instantly', (
    tester,
  ) async {
    final service = ReplyService();
    await tester.pumpWidget(
      MaterialApp(
        home: MahubiriCommentsScreen(
          sermon: sermon,
          accountService: service,
          initialCount: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jibu'));
    await tester.pumpAndSettle();
    expect(find.text('Unamjibu Asha'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Karibu sana!');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tuma maoni'));
    await tester.pump();
    expect(service.posted?['parent_id'], 'root-1');
    expect(find.text('Karibu sana!'), findsOneWidget);
    expect(find.text('Jifunze Biblia'), findsOneWidget);
    expect(find.byIcon(Icons.verified), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    service.pending.complete({
      'id': 'reply-1',
      'parent_id': 'root-1',
      'author': 'Jifunze Biblia',
      'body': 'Karibu sana!',
      'is_official': true,
      'mine': true,
      'reply_count': 0,
      'status': 'approved',
      'comment_count': 2,
    });
    await tester.pumpAndSettle();
    expect(find.text('Karibu sana!'), findsOneWidget);
    expect(find.byTooltip('Akaunti rasmi ya Jifunze Biblia'), findsOneWidget);
    expect(find.text('Inatumwa…'), findsNothing);
    await tester.tap(find.text('Ficha majibu'));
    await tester.pumpAndSettle();
    expect(find.text('Karibu sana!'), findsNothing);
    expect(find.text('Ona majibu (1)'), findsOneWidget);
  });

  testWidgets('Failed reply restores draft and original count', (tester) async {
    final service = ReplyService();
    await tester.pumpWidget(
      MaterialApp(
        home: MahubiriCommentsScreen(
          sermon: sermon,
          accountService: service,
          initialCount: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jibu'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Karibu sana!');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tuma maoni'));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
    service.pending.completeError(const AccountException('Jaribu tena.'));
    await tester.pumpAndSettle();
    expect(find.text('Unamjibu Asha'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Karibu sana!',
    );
    expect(find.byIcon(Icons.verified), findsNothing);
  });
}
