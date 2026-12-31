import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/mahubiri_account.dart';
import 'package:jifunzebiblia/models/sermon.dart';
import 'package:jifunzebiblia/screens/mahubiri_comments_screen.dart';
import 'package:jifunzebiblia/screens/sermon_engagement_panel.dart';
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

class FakeCommentService extends MahubiriAccountService {
  final post = Completer<Map<String, dynamic>>();
  final comments = <Map<String, dynamic>>[];
  final requests = <String>[];

  @override
  MahubiriAccount get user => const MahubiriAccount(
    registrationConfirmed: true,
    id: 1,
    email: 'test@example.com',
    fullName: 'Test User',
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
    requests.add(method);
    if (path.endsWith('/engagement/')) {
      return {
        'liked': false,
        'saved': false,
        'like_count': 0,
        'comment_count': comments.length,
        'comments_enabled': true,
      };
    }
    if (method == 'GET') {
      return {'results': comments, 'count': comments.length, 'next': null};
    }
    if (method == 'POST') {
      final result = await post.future;
      comments.insert(0, result);
      return result;
    }
    if (method == 'DELETE') {
      comments.clear();
      return {};
    }
    throw StateError('Unexpected request');
  }
}

Future<void> openComments(
  WidgetTester tester,
  FakeCommentService service,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SermonEngagementPanel(
          sermon: sermon,
          accountService: service,
          onNavigate: () async {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.chat_bubble_outline));
  await tester.pumpAndSettle();
}

Finder inSheet(Finder matching) => find.descendant(
  of: find.byType(MahubiriCommentsScreen),
  matching: matching,
);

void main() {
  testWidgets('New comment and count appear before server confirms', (
    tester,
  ) async {
    final service = FakeCommentService();
    await openComments(tester, service);
    expect(inSheet(find.text('0')), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Amina!');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tuma maoni'));
    await tester.pump();
    expect(inSheet(find.text('Amina!')), findsOneWidget);
    expect(inSheet(find.text('1')), findsOneWidget);
    expect(inSheet(find.text('Inatumwa…')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SermonEngagementPanel),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(service.post.isCompleted, isFalse);
    service.post.complete({
      'id': 'comment-1',
      'author': 'Test User',
      'body': 'Amina!',
      'mine': true,
      'status': 'approved',
      'comment_count': 1,
      'created_at': DateTime.now().toIso8601String(),
    });
    await tester.pumpAndSettle();
    expect(inSheet(find.text('Amina!')), findsOneWidget);
    expect(inSheet(find.text('Inatumwa…')), findsNothing);
    expect(inSheet(find.text('1')), findsOneWidget);
    await tester.tap(find.byTooltip('Funga maoni'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(SermonEngagementPanel),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Failed submission restores draft and count', (tester) async {
    final service = FakeCommentService();
    await openComments(tester, service);
    await tester.enterText(find.byType(TextField), 'Amina!');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tuma maoni'));
    await tester.pump();
    expect(inSheet(find.text('1')), findsOneWidget);
    service.post.completeError(const AccountException('Jaribu tena.'));
    await tester.pumpAndSettle();
    expect(inSheet(find.text('0')), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Amina!');
    expect(inSheet(find.text('Jaribu tena.')), findsOneWidget);
  });
}
