import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/audio_content_type.dart';

void main() {
  group('Audio content type identification', () {
    test('01 - Identifies Bible chapter', () {
      expect(
        AudioContentType.fromMediaId('audio|mathayo|1'),
        AudioContentType.bibleChapter,
      );
    });

    test('02 - Identifies another Bible book', () {
      expect(
        AudioContentType.fromMediaId('audio|mwanzo|50'),
        AudioContentType.bibleChapter,
      );
    });

    test('03 - Identifies hymn 001', () {
      expect(AudioContentType.fromMediaId('tenzi|1'), AudioContentType.hymn);
    });

    test('04 - Identifies hymn 066', () {
      expect(AudioContentType.fromMediaId('tenzi|66'), AudioContentType.hymn);
    });

    test('05 - Rejects null media ID', () {
      expect(AudioContentType.fromMediaId(null), AudioContentType.none);
    });

    test('06 - Rejects empty media ID', () {
      expect(AudioContentType.fromMediaId(''), AudioContentType.none);
    });

    test('07 - Rejects unknown content type', () {
      expect(AudioContentType.fromMediaId('music|66'), AudioContentType.none);
    });

    test('08 - Rejects non-numeric hymn number', () {
      expect(AudioContentType.fromMediaId('tenzi|abc'), AudioContentType.none);
    });

    test('09 - Rejects zero and negative hymn numbers', () {
      for (final id in ['tenzi|0', 'tenzi|-1']) {
        expect(AudioContentType.fromMediaId(id), AudioContentType.none);
      }
    });

    test('10 - Rejects invalid Bible chapter numbers', () {
      for (final id in [
        'audio|mathayo|0',
        'audio|mathayo|-1',
        'audio|mathayo|abc',
      ]) {
        expect(AudioContentType.fromMediaId(id), AudioContentType.none);
      }
    });

    test('11 - Rejects empty Bible book identifier', () {
      expect(AudioContentType.fromMediaId('audio||1'), AudioContentType.none);
    });

    test('12 - Rejects malformed media identifiers', () {
      for (final id in [
        'audio',
        'tenzi',
        'audio|mathayo',
        'tenzi|66|extra',
        'audio|mathayo|1|extra',
      ]) {
        expect(AudioContentType.fromMediaId(id), AudioContentType.none);
      }
    });

    test('13 - Content types remain independent', () {
      expect(
        AudioContentType.fromMediaId('audio|mathayo|66'),
        isNot(AudioContentType.hymn),
      );

      expect(
        AudioContentType.fromMediaId('tenzi|66'),
        isNot(AudioContentType.bibleChapter),
      );
    });

    test('14 - Identifies all 161 hymn media IDs', () {
      for (int number = 1; number <= 161; number++) {
        expect(
          AudioContentType.fromMediaId('tenzi|$number'),
          AudioContentType.hymn,
        );
      }
    });

    test('15 - Content identification is not availability', () {
      expect(AudioContentType.fromMediaId('tenzi|64'), AudioContentType.hymn);
    });
  });
}
