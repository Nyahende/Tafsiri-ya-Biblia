import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/mahubiri_series.dart';
import 'package:jifunzebiblia/models/sermon.dart';
import 'package:jifunzebiblia/screens/mahubiri_screen.dart';
import 'package:jifunzebiblia/services/mahubiri_account_service.dart';
import 'package:jifunzebiblia/services/mahubiri_api.dart';

const davidId = '10000000-0000-4000-8000-000000000001';
const actsId = '10000000-0000-4000-8000-000000000002';

const david = MahubiriSeries(
  id: davidId,
  title: 'Mfalme Daudi',
  description: 'Safari ya imani',
  episodeCount: 2,
  cover: null,
);
const acts = MahubiriSeries(
  id: actsId,
  title: 'Matendo ya Mitume',
  description: '',
  episodeCount: 1,
  cover: null,
);

Sermon sermon(String id, String title, {String? seriesId, int? number}) =>
    Sermon(
      id: id,
      title: title,
      description: '',
      preacher: 'Michael Nyahende',
      seriesId: seriesId,
      seriesTitle: seriesId == davidId
          ? david.title
          : seriesId == actsId
          ? acts.title
          : null,
      episodeNumber: number,
      scriptures: const [],
      durationSeconds: 600,
      hasThumbnail: false,
      commentsEnabled: true,
    );

final first = sermon(
  '20000000-0000-4000-8000-000000000001',
  'Samweli',
  seriesId: davidId,
  number: 1,
);
final second = sermon(
  '20000000-0000-4000-8000-000000000002',
  'Siku saba',
  seriesId: davidId,
  number: 2,
);
final other = sermon(
  '20000000-0000-4000-8000-000000000003',
  'Pentekoste',
  seriesId: actsId,
  number: 1,
);
final standalone = sermon(
  '20000000-0000-4000-8000-000000000004',
  'Mahubiri binafsi',
);

class FakeCatalog extends MahubiriApi {
  final requests = <String>[];

  @override
  Future<MahubiriSeriesPage> seriesCatalog({
    String query = '',
    int page = 1,
  }) async {
    requests.add('series:$query:$page');
    return MahubiriSeriesPage(
      items: query == 'Pentekoste' ? [acts] : [david, acts],
      hasMore: false,
    );
  }

  @override
  Future<SermonPage> standaloneCatalog({
    String query = '',
    int page = 1,
  }) async {
    requests.add('standalone:$query:$page');
    return SermonPage(items: query.isEmpty ? [standalone] : [], hasMore: false);
  }

  @override
  Future<SermonPage> seriesEpisodes(String seriesId, {int page = 1}) async {
    requests.add('episodes:$seriesId:$page');
    if (seriesId == davidId) {
      return SermonPage(
        items: page == 1 ? [first] : [second],
        hasMore: page == 1,
      );
    }
    return SermonPage(items: [other], hasMore: false);
  }
}

class GuestAccount extends MahubiriAccountService {
  @override
  Future<void> restore() async {}

  @override
  Future<Map<String, dynamic>> publicRequest(
    String path, {
    Map<String, String>? query,
  }) async => {
    'liked': false,
    'saved': false,
    'like_count': 0,
    'comment_count': 0,
    'comments_enabled': true,
  };
}

void main() {
  test('Parses series metadata and count', () {
    final result = MahubiriSeriesPage.fromJson({
      'results': [
        {
          'id': davidId,
          'title': david.title,
          'episode_count': 2,
          'description': david.description,
          'cover': null,
        },
      ],
      'next': '/series/?page=2',
    });
    expect(result.items.single.episodeCount, 2);
    expect(result.items.single.cover, isNull);
    expect(result.hasMore, isTrue);
    expect(
      () => MahubiriSeries.fromJson({
        'id': '../admin',
        'title': 'x',
        'episode_count': 1,
      }),
      throwsFormatException,
    );
  });

  testWidgets('Collection landing and episode picker are separated', (
    tester,
  ) async {
    final api = FakeCatalog();
    final account = GuestAccount();
    await tester.pumpWidget(
      MaterialApp(
        home: MahubiriScreen(api: api, accountService: account),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mfalme Daudi'), findsOneWidget);
    expect(find.text('Matendo ya Mitume'), findsOneWidget);
    expect(find.text('Vipindi 2'), findsOneWidget);
    expect(find.text('Mahubiri mengine'), findsOneWidget);
    expect(find.text('Samweli'), findsNothing);
    await tester.tap(find.text('Mfalme Daudi'));
    await tester.pumpAndSettle();
    expect(find.byType(MahubiriSeriesScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Samweli'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Samweli'), findsOneWidget);
    expect(find.text('Pentekoste'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Ona vipindi zaidi'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Ona vipindi zaidi'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Siku saba'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Siku saba'), findsOneWidget);
    expect(
      api.requests,
      containsAll([
        'series::1',
        'standalone::1',
        'episodes:$davidId:1',
        'episodes:$davidId:2',
      ]),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Search keeps matching series grouped', (tester) async {
    final api = FakeCatalog();
    await tester.pumpWidget(
      MaterialApp(
        home: MahubiriScreen(api: api, accountService: GuestAccount()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tafuta mahubiri'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Pentekoste');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Matendo ya Mitume'), findsOneWidget);
    expect(find.text('Mfalme Daudi'), findsNothing);
    expect(find.text('Mahubiri mengine'), findsNothing);
    expect(api.requests, contains('series:Pentekoste:1'));
    expect(api.requests, contains('standalone:Pentekoste:1'));
  });
}
