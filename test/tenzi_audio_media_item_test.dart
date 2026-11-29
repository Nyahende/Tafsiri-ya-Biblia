import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/models/tenzi.dart';
import 'package:jifunzebiblia/models/audio_content_type.dart';
import 'package:jifunzebiblia/services/tenzi_audio_catalog.dart';
import 'package:jifunzebiblia/services/tenzi_audio_media_item.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final catalog = TenziAudioCatalog.instance;

  const hymn = Tenzi(
    number: 66,
    title: 'PO POTE MASHAMBA YAJAA',
    lyrics: 'Test lyrics',
  );

  late TenziAudioTrack track;

  setUpAll(() async {
    await catalog.load();
    track = catalog.findTrack(66)!;
  });

  group('Tenzi media metadata', () {
    test('01 - Correct media ID', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.id, 'tenzi|66');
    });

    test('02 - Correct album name', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.album, 'Tenzi za Rohoni');
    });

    test('03 - Correct hymn title and number', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.title, '066 - PO POTE MASHAMBA YAJAA');
    });

    test('04 - Correct artist attribution', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.artist, 'Jifunze Biblia');
    });

    test('05 - Duration matches manifest', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.duration, track.duration);
      expect(item.duration, isNotNull);
      expect(item.duration!.inMilliseconds, greaterThan(0));
    });

    test('06 - Recording is marked playable', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.playable, isTrue);
    });

    test('07 - Correct content type metadata', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.extras!['contentType'], 'hymn');
      expect(AudioContentType.fromMediaId(item.id), AudioContentType.hymn);
    });

    test('08 - Correct hymn number and title metadata', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.extras!['hymnNumber'], 66);
      expect(item.extras!['hymnTitle'], 'PO POTE MASHAMBA YAJAA');
    });

    test('09 - Correct streaming URL', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(
        item.extras!['audioUrl'],
        'https://audio.jifunzebiblia.co.tz/v1/sw/tenzi/066.mp3',
      );
    });

    test('10 - Correct remote storage path', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.extras!['remotePath'], 'v1/sw/tenzi/066.mp3');
    });

    test('11 - Correct integrity metadata', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.extras!['bytes'], track.bytes);
      expect(item.extras!['sha256'], track.sha256);
    });

    test('12 - Rejects mismatched hymn and recording', () {
      const wrongHymn = Tenzi(
        number: 92,
        title: 'NATAKA NIMJUE YESU',
        lyrics: '',
      );

      expect(
        () => createTenziMediaItem(hymn: wrongHymn, track: track),
        throwsArgumentError,
      );
    });

    test('13 - Rejects empty hymn title', () {
      const emptyHymn = Tenzi(number: 66, title: '', lyrics: '');

      expect(
        () => createTenziMediaItem(hymn: emptyHymn, track: track),
        throwsArgumentError,
      );
    });

    test('14 - Removes unnecessary title whitespace', () {
      const paddedHymn = Tenzi(
        number: 66,
        title: '  PO POTE MASHAMBA YAJAA  ',
        lyrics: '',
      );

      final item = createTenziMediaItem(hymn: paddedHymn, track: track);

      expect(item.title, '066 - PO POTE MASHAMBA YAJAA');
      expect(item.extras!['hymnTitle'], hymn.title);
    });

    test('15 - All 104 recordings produce unique media IDs', () {
      final ids = <String>{};

      for (final recording in catalog.tracks) {
        final testHymn = Tenzi(
          number: recording.number,
          title: 'Test Hymn ${recording.number}',
          lyrics: '',
        );

        final item = createTenziMediaItem(hymn: testHymn, track: recording);

        expect(ids.add(item.id), isTrue);
        expect(item.id, recording.mediaId);
        expect(item.duration, recording.duration);
        expect(item.extras!['hymnNumber'], recording.number);
        expect(AudioContentType.fromMediaId(item.id), AudioContentType.hymn);
      }

      expect(ids.length, 104);
    });

    test('16 - Hymn metadata excludes Bible chapter fields', () {
      final item = createTenziMediaItem(hymn: hymn, track: track);

      expect(item.extras!.containsKey('bookId'), isFalse);
      expect(item.extras!.containsKey('bookName'), isFalse);
      expect(item.extras!.containsKey('chapterNumber'), isFalse);
    });
  });
}
