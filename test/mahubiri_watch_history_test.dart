import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jifunzebiblia/services/mahubiri_watch_history.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('newest plays first; replay moves an item instead of duplicating it', () async {
    await MahubiriWatchHistory.record(id(1), 'One');
    await MahubiriWatchHistory.record(id(2), 'Two');
    await MahubiriWatchHistory.record(id(1), 'One updated');
    final entries = await MahubiriWatchHistory.entries();
    expect(entries.map((entry) => entry.id), [id(1), id(2)]);
    expect(entries.first.title, 'One updated');
  });

  test('concurrent records serialize and history remains bounded', () async {
    await Future.wait([
      for (var i = 0; i < 33; i++) MahubiriWatchHistory.record(id(i), 'Sermon $i'),
    ]);
    final entries = await MahubiriWatchHistory.entries();
    expect(entries.length, 30);
    expect(entries.first.id, id(32));
    expect(entries.last.id, id(3));
  });

  test('clear removes only the watch history, preserving saved verses', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_bible_bookmarks', '[]');
    await MahubiriWatchHistory.record(id(1), 'One');
    await MahubiriWatchHistory.clear();
    expect(await MahubiriWatchHistory.entries(), isEmpty);
    expect(prefs.getString('saved_bible_bookmarks'), '[]');
  });

  test('ignores malformed records and duplicate IDs', () async {
    final prefs = await SharedPreferences.getInstance();
    final entry = {'id': id(1), 'title': 'One', 'watchedAt': '2026-12-29T12:00:00'};
    await prefs.setString('mahubiri_watch_history_v1', jsonEncode([
      entry, entry, {'id': 'bad', 'title': 'bad'}, 23,
    ]));
    expect((await MahubiriWatchHistory.entries()).length, 1);
  });
}
