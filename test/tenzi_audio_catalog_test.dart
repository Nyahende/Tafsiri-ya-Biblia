import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jifunzebiblia/services/tenzi_audio_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final catalog = TenziAudioCatalog.instance;

  setUpAll(() async {
    await catalog.load();
  });

  test('01 - Manifest loads successfully', () {
    expect(catalog.isLoaded, isTrue);
  });

  test('02 - Total hymns equals 161', () {
    expect(catalog.expectedHymns, 161);
  });

  test('03 - Available recordings equal 104', () {
    expect(catalog.availableHymns, 104);
  });

  test('04 - Missing recordings equal 57', () {
    expect(catalog.missingHymns, 57);
  });

  test('05 - Hymn 001 has audio', () {
    expect(catalog.hasAudio(1), isTrue);
  });

  test('06 - Hymn 064 has no audio', () {
    expect(catalog.hasAudio(64), isFalse);
    expect(catalog.findTrack(64), isNull);
  });

  test('07 - Hymn 066 has audio', () {
    expect(catalog.hasAudio(66), isTrue);
  });

  test('08 - Hymn 092 has audio', () {
    expect(catalog.hasAudio(92), isTrue);
  });

  test('09 - Hymn 091 has no audio', () {
    expect(catalog.hasAudio(91), isFalse);
  });

  test('10 - Streaming URL is correct', () {
    final track = catalog.findTrack(1)!;

    expect(
      track.audioUrl,
      'https://audio.jifunzebiblia.co.tz/v1/sw/tenzi/001.mp3',
    );
  });

  test('11 - Media ID lookup works', () {
    final track = catalog.findByMediaId('tenzi|66');

    expect(track, isNotNull);
    expect(track!.number, 66);
  });

  test('12 - Invalid media IDs are rejected', () {
    expect(catalog.findByMediaId('invalid'), isNull);
    expect(catalog.findByMediaId('audio|mathayo|1'), isNull);
    expect(catalog.findByMediaId('tenzi|abc'), isNull);
  });

  test('13 - Invalid hymn numbers return no recording', () {
    expect(catalog.findTrack(0), isNull);
    expect(catalog.findTrack(-1), isNull);
    expect(catalog.findTrack(162), isNull);
  });

  test('14 - All recordings have valid metadata', () {
    for (final track in catalog.tracks) {
      final padded = track.number.toString().padLeft(3, '0');

      expect(track.bytes, greaterThan(0));
      expect(track.sha256, matches(RegExp(r'^[a-f0-9]{64}$')));
      expect(track.durationMs, isNotNull);
      expect(track.durationMs!, greaterThan(0));
      expect(track.remotePath, 'v1/sw/tenzi/$padded.mp3');
    }
  });

  test('15 - All media IDs are unique', () {
    final ids = catalog.tracks.map((track) => track.mediaId).toSet();

    expect(ids.length, 104);
  });

  test('16 - All hymn numbers are correctly classified', () async {
    final raw = await rootBundle.loadString(
      'assets/data/tenzi_audio_manifest.json',
    );

    final manifest = jsonDecode(raw) as Map<String, dynamic>;

    final available = (manifest['hymns'] as List)
        .map((item) => item['number'] as int)
        .toSet();

    int availableCount = 0;
    int missingCount = 0;

    for (int number = 1; number <= 161; number++) {
      expect(
        catalog.hasAudio(number),
        available.contains(number),
        reason: 'Incorrect classification for hymn $number',
      );

      if (catalog.hasAudio(number)) {
        availableCount++;
      } else {
        missingCount++;
      }
    }

    expect(availableCount, 104);
    expect(missingCount, 57);
  });
}
