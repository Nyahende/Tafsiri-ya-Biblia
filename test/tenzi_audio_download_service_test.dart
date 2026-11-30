import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/services/tenzi_audio_catalog.dart';
import 'package:jifunzebiblia/services/tenzi_audio_download_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final catalog = TenziAudioCatalog.instance;
  final downloads = TenziAudioDownloadService.instance;
  late Directory temporaryRoot;
  late Directory hymnDirectory;
  late Directory bibleDirectory;
  late File bibleFile;
  late TenziAudioTrack track;
  const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUpAll(() async {
    temporaryRoot = await Directory.systemTemp.createTemp(
      'tenzi_download_test_',
    );
    messenger.setMockMethodCallHandler(pathChannel, (call) async {
      if (call.method == 'getApplicationSupportDirectory') {
        return temporaryRoot.path;
      }
      throw MissingPluginException(call.method);
    });
    await catalog.load();
    track = catalog.findTrack(1)!;
    hymnDirectory = Directory('${temporaryRoot.path}/tenzi_audio_downloads');
    bibleDirectory = Directory('${temporaryRoot.path}/audio_bible_downloads');
    await hymnDirectory.create(recursive: true);
    await bibleDirectory.create(recursive: true);
    bibleFile = File('${bibleDirectory.path}/mathayo_1.mp3');
    await bibleFile.writeAsBytes([1, 2, 3, 4]);
    await File('${hymnDirectory.path}/001.mp3.part').writeAsBytes([1, 2, 3]);
    await File('${hymnDirectory.path}/001.mp3').writeAsBytes([4, 5, 6]);
    await downloads.initialize();
  });

  tearDownAll(() async {
    messenger.setMockMethodCallHandler(pathChannel, null);
    if (await temporaryRoot.exists()) {
      await temporaryRoot.delete(recursive: true);
    }
  });

  test('01 - Download directory exists', () async {
    expect(await hymnDirectory.exists(), isTrue);
  });
  test('02 - Incomplete downloads are removed', () async {
    expect(await File('${hymnDirectory.path}/001.mp3.part').exists(), isFalse);
  });
  test('03 - Invalid recording is not marked downloaded', () {
    expect(downloads.isDownloaded(track), isFalse);
  });
  test('04 - Invalid recording cannot be played locally', () async {
    expect(await downloads.localFile(track), isNull);
  });
  test('05 - Initial downloaded count is zero', () {
    expect(downloads.downloadedCount, 0);
  });
  test('06 - Initial download state is inactive', () {
    expect(downloads.isDownloading(track), isFalse);
  });
  test('07 - Inactive download has no progress', () {
    expect(downloads.progress(track), isNull);
  });
  test('08 - Invalid recording occupies no valid download bytes', () async {
    expect(await downloads.bytesForTrack(track), 0);
  });
  test('09 - Invalid recording can be deleted', () async {
    expect(await downloads.deleteTrack(track), isTrue);
    expect(await File('${hymnDirectory.path}/001.mp3').exists(), isFalse);
  });
  test('10 - Cancelling an inactive download is safe', () {
    downloads.cancel(track);
    expect(downloads.isDownloading(track), isFalse);
  });
  test('11 - Bible download remains untouched', () async {
    expect(await bibleFile.exists(), isTrue);
    expect(await bibleFile.readAsBytes(), [1, 2, 3, 4]);
  });
  test('12 - Bible download directory remains intact', () async {
    expect(await bibleDirectory.exists(), isTrue);
  });
}
