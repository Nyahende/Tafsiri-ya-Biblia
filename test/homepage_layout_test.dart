import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/screens/home_screen.dart';
import 'package:jifunzebiblia/services/mahubiri_api.dart';

Future<void> mountHomeFeatures(
  WidgetTester tester, {
  double width = 360,
  double scale = 1,
  required List<String> taps,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Center(
            child: SizedBox(
              width: width,
              child: SingleChildScrollView(
                child: HomeFeatureSection(
                  sermon: null,
                  api: MahubiriApi(),
                  onTenzi: () => taps.add('tenzi'),
                  onRead: () => taps.add('read'),
                  onListen: () => taps.add('listen'),
                  onTeachings: () => taps.add('teachings'),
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
  testWidgets('Tenzi, Bible row and wide Mafundisho appear in order', (
    tester,
  ) async {
    final taps = <String>[];
    await mountHomeFeatures(tester, taps: taps);

    final tenzi = find.text('Tenzi za Rohoni');
    final read = find.text('Soma Biblia');
    final listen = find.text('Sikiliza Biblia');
    final teachings = find.text('Mafundisho');
    final cover = find.byType(AspectRatio);
    expect(tenzi, findsOneWidget);
    expect(find.text('Soma na sikiliza nyimbo za rohoni.'), findsOneWidget);
    expect(teachings, findsOneWidget);
    expect(find.text('Mahubiri'), findsNothing);
    expect(tester.getCenter(tenzi).dy, lessThan(tester.getCenter(read).dy));
    expect(tester.getCenter(read).dy, tester.getCenter(listen).dy);
    expect(tester.getCenter(read).dx, lessThan(tester.getCenter(listen).dx));
    expect(
      tester.getTopLeft(cover).dy,
      greaterThan(tester.getBottomLeft(read).dy),
    );
    expect(tester.getSize(cover).width, 360);
    expect(tester.getSize(cover).height, closeTo(202.5, 0.1));
    expect(
      tester.getBottomLeft(cover).dy,
      lessThan(tester.getTopLeft(teachings).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('All four features remain tappable, including offline cover', (
    tester,
  ) async {
    final taps = <String>[];
    await mountHomeFeatures(tester, taps: taps);

    await tester.tap(find.text('Tenzi za Rohoni'));
    await tester.tap(find.text('Soma Biblia'));
    await tester.tap(find.text('Sikiliza Biblia'));
    await tester.tapAt(tester.getCenter(find.byIcon(Icons.play_arrow_rounded)));
    await tester.tapAt(tester.getCenter(find.text('Mafundisho')));
    expect(taps, ['tenzi', 'read', 'listen', 'teachings', 'teachings']);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home features fit narrow screens with enlarged text', (
    tester,
  ) async {
    await mountHomeFeatures(tester, width: 260, scale: 1.8, taps: []);
    expect(find.text('Mafundisho'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
