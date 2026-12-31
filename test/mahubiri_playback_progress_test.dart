import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/screens/mahubiri_screen.dart';
import 'package:jifunzebiblia/services/mahubiri_playback_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mahubiri_series_test.dart'
    show FakeCatalog, GuestAccount, first, second;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'guest checkpoint persists, rewinds and removes completed videos',
    () async {
      const duration = Duration(minutes: 10);
      await MahubiriPlaybackProgress.save(
        first,
        const Duration(minutes: 2),
        duration,
      );
      final saved = (await MahubiriPlaybackProgress.entry(first.id))!;
      expect(saved.position, const Duration(minutes: 2));
      expect(saved.fraction, closeTo(.2, .001));
      expect(saved.sermon.title, first.title);
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      expect(
        (await MahubiriPlaybackProgress.entries()).single.sermon.id,
        first.id,
      );
      await MahubiriPlaybackProgress.save(
        first,
        const Duration(minutes: 1),
        duration,
      );
      expect(
        (await MahubiriPlaybackProgress.entry(first.id))!.position,
        const Duration(minutes: 1),
      );
      await MahubiriPlaybackProgress.save(first, duration, duration);
      expect(await MahubiriPlaybackProgress.entries(), isEmpty);
    },
  );

  test(
    'multiple videos retain separate positions and most recent first',
    () async {
      const duration = Duration(minutes: 10);
      await Future.wait([
        MahubiriPlaybackProgress.save(
          first,
          const Duration(seconds: 90),
          duration,
        ),
        MahubiriPlaybackProgress.save(
          second,
          const Duration(seconds: 30),
          duration,
        ),
      ]);
      final entries = await MahubiriPlaybackProgress.entries();
      expect(entries.map((e) => e.sermon.id), [second.id, first.id]);
      await MahubiriPlaybackProgress.remove(second.id);
      expect(
        (await MahubiriPlaybackProgress.entries()).single.sermon.id,
        first.id,
      );
    },
  );

  testWidgets('guest sees continue watching section and progress', (
    tester,
  ) async {
    final entry = MahubiriPlaybackEntry(
      sermon: first,
      position: const Duration(minutes: 2),
      duration: const Duration(minutes: 10),
      updatedAt: DateTime.now(),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MahubiriScreen(
          api: FakeCatalog(),
          accountService: GuestAccount(),
          progressLoader: () async => [entry],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Endelea kutazama'), findsOneWidget);
    expect(find.text('Endelea 2:00 / 10:00'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is LinearProgressIndicator && w.value == .2,
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        home: MahubiriScreen(
          api: FakeCatalog(),
          accountService: GuestAccount(),
          progressLoader: () async => [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Endelea kutazama'), findsNothing);
  });
}
