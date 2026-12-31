import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/sermon.dart';
import 'package:jifunzebiblia/screens/mahubiri_sermon_header.dart';

const _sermon = Sermon(
  id: '00000000-0000-4000-8000-000000000001',
  title: 'Utamhuzunikia Sauli hata lini?',
  description: 'Maelezo',
  preacher: 'Msimuliaji: Michael Nyahende',
  seriesId: 'series',
  seriesTitle: 'Mfalme Sauli na Daudi',
  episodeNumber: 1,
  scriptures: ['1 Samweli 16:1'],
  durationSeconds: 600,
  hasThumbnail: true,
  commentsEnabled: true,
);

Future<void> _mount(
  WidgetTester tester, {
  Sermon sermon = _sermon,
  bool compact = false,
  double width = 360,
  double scale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: Center(
                child: SizedBox(
                  width: width,
                  child: MahubiriSermonHeader(
                    sermon: sermon,
                    compact: compact,
                    showScriptures: compact,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('Editorial title, series, episode and narrator are separated', (
    tester,
  ) async {
    await _mount(tester);
    final title = tester.widget<Text>(find.text(_sermon.title));
    expect(title.style?.fontFamily, 'MahubiriLora');
    expect(find.text('Mfalme Sauli na Daudi'), findsOneWidget);
    expect(find.text('Sehemu ya Kwanza'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.textSpan?.toPlainText() == 'Msimuliaji: Michael Nyahende',
      ),
      findsOneWidget,
    );
    expect(find.text('1 Samweli 16:1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Compact feed retains scriptures and wraps at large text sizes', (
    tester,
  ) async {
    await _mount(tester, compact: true, width: 240, scale: 1.7);
    expect(find.text(_sermon.title), findsOneWidget);
    expect(find.text('Sehemu ya Kwanza'), findsOneWidget);
    expect(find.text('1 Samweli 16:1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Missing optional metadata does not show empty labels', (
    tester,
  ) async {
    const short = Sermon(
      id: '00000000-0000-4000-8000-000000000002',
      title: 'Mahubiri',
      description: '',
      preacher: '',
      seriesId: null,
      seriesTitle: null,
      episodeNumber: null,
      scriptures: [],
      durationSeconds: 60,
      hasThumbnail: false,
      commentsEnabled: true,
    );
    await _mount(tester, sermon: short);
    expect(find.text('Mahubiri'), findsOneWidget);
    expect(find.byIcon(Icons.mic_none_rounded), findsNothing);
    expect(find.textContaining('Sehemu ya'), findsNothing);
  });
}
