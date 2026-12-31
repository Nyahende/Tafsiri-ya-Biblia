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

class FakeAccountService extends MahubiriAccountService {
  bool liked = false;
  final requests = <String>[];
  final pending = <Completer<Map<String, dynamic>>>[];

  @override
  MahubiriAccount get user => const MahubiriAccount(
    registrationConfirmed: true,
    id: 1,
    email: 'test@example.com',
    fullName: 'Test',
  );

  Map<String, dynamic> get summary => {
    'liked': liked,
    'saved': false,
    'like_count': liked ? 11 : 10,
    'comment_count': 0,
    'comments_enabled': true,
  };

  @override
  Future<void> restore() async {}

  @override
  Future<Map<String, dynamic>> privateRequest(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? query,
  }) {
    if (path.endsWith('/comments/')) {
      return Future.value({'results': [], 'next': null});
    }
    if (method == 'GET') return Future.value(summary);
    requests.add(method);
    final next = Completer<Map<String, dynamic>>();
    pending.add(next);
    return next.future;
  }

  void confirm(int index, bool value) {
    liked = value;
    pending[index].complete(summary);
  }
}

Future<void> mountPanel(
  WidgetTester tester,
  FakeAccountService service, {
  Future<void> Function()? onNavigate,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SermonEngagementPanel(
          sermon: sermon,
          accountService: service,
          onNavigate: onNavigate ?? () async {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Heart and count update before the server responds; rapid unlike is queued',
    (tester) async {
      final service = FakeAccountService();
      await mountPanel(tester, service);
      expect(find.text('10'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.favorite_border));
      await tester.pump();
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.text('11'), findsOneWidget);
      expect(service.requests, ['PUT']);
      await tester.pump(const Duration(milliseconds: 110));
      final scale = tester.widget<ScaleTransition>(
        find
            .ancestor(
              of: find.byIcon(Icons.favorite),
              matching: find.byType(ScaleTransition),
            )
            .first,
      );
      expect(scale.scale.value, greaterThan(1.0));

      await tester.tap(find.byIcon(Icons.favorite));
      await tester.pump();
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(service.requests, ['PUT']);
      service.confirm(0, true);
      await tester.pump();
      expect(service.requests, ['PUT', 'DELETE']);
      expect(find.text('10'), findsOneWidget);
      service.confirm(1, false);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    },
  );

  testWidgets('Rejected like rolls back count and heart', (tester) async {
    final service = FakeAccountService();
    await mountPanel(tester, service);
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    expect(find.text('11'), findsOneWidget);
    service.pending.single.completeError(
      const AccountException('Jaribu tena.'),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
  });

  testWidgets('Comments open in a draggable sheet without the pause callback', (
    tester,
  ) async {
    final service = FakeAccountService();
    var pauses = 0;
    await mountPanel(
      tester,
      service,
      onNavigate: () async {
        pauses++;
      },
    );
    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    await tester.pumpAndSettle();
    expect(pauses, 0);
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    expect(find.byType(MahubiriCommentsScreen), findsOneWidget);
    expect(find.text('Bado hakuna maoni.'), findsOneWidget);
    await tester.tap(find.byTooltip('Funga maoni'));
    await tester.pumpAndSettle();
    expect(find.byType(MahubiriCommentsScreen), findsNothing);
    expect(pauses, 0);
  });
}
