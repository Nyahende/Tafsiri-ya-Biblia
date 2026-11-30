import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/services/bible_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'All 66 books resolve by ID, Swahili name and English metadata',
    () async {
      final data =
          jsonDecode(await rootBundle.loadString('assets/data/bible.json'))
              as Map<String, dynamic>;
      final books = (data['books'] as List).cast<Map<String, dynamic>>();
      expect(books.length, 66);
      for (final book in books) {
        final id = book['id'] as String;
        final chapter = (book['chapters'] as Map<String, dynamic>)['1'] as List;
        final first = chapter.first as Map<String, dynamic>;
        for (final field in ['id', 'name', 'englishName']) {
          final name = book[field] as String;
          for (final key in [
            name,
            '  ${name.toUpperCase()}  ',
            name.replaceAll(' ', '_'),
          ]) {
            expect(await BibleService.resolveBookId(key), id, reason: key);
            final verse = await BibleService.getReferenceVerse(
              bookId: key,
              chapterNumber: 1,
              verseNumber: first['number'] as int,
            );
            expect(verse.bookId, id, reason: key);
            expect(verse.verseText, first['text'], reason: key);
          }
        }
        final verses = await BibleService.getVerses(
          bookName: book['name'] as String,
          chapterNumber: 1,
        );
        expect(verses.first.text, first['text'], reason: id);
      }
    },
  );

  const aliases = {
    'ezekiel': 'ezekieli',
    'zakaria': 'zekaria',
    'Daniel': 'danieli',
    'Joel': 'Yoeli',
    'mambo_ya_walawi': 'mambo ya walawi',
    '1_mambo_ya_nyakati': '1_nyakati',
    'matendo_ya_mitume': 'matendo',
    'Obadia': 'obadiah',
  };
  for (final entry in aliases.entries) {
    test('Alias ${entry.key} resolves to ${entry.value}', () async {
      expect(await BibleService.resolveBookId(entry.key), entry.value);
      final a = await BibleService.getReferenceVerse(
        bookId: entry.key,
        chapterNumber: 1,
        verseNumber: 1,
      );
      final b = await BibleService.getReferenceVerse(
        bookId: entry.value,
        chapterNumber: 1,
        verseNumber: 1,
      );
      expect(a.bookId, b.bookId);
      expect(a.verseText, b.verseText);
    });
  }
  test('Unknown book is rejected', () async {
    await expectLater(
      BibleService.resolveBookId('not-a-book'),
      throwsA(isA<BibleDataException>()),
    );
  });
  test('Invalid chapter is rejected', () async {
    await expectLater(
      BibleService.getReferenceVerse(
        bookId: 'ezekiel',
        chapterNumber: 999,
        verseNumber: 1,
      ),
      throwsA(isA<BibleDataException>()),
    );
  });
  test('Invalid verse is rejected', () async {
    await expectLater(
      BibleService.getReferenceVerse(
        bookId: 'zakaria',
        chapterNumber: 1,
        verseNumber: 999,
      ),
      throwsA(isA<BibleDataException>()),
    );
  });
}
