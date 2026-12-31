import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/services/tenzi_audio_catalog.dart';
import 'package:jifunzebiblia/services/tenzi_audio_download_service.dart';

// Flutter tests normally replace HTTP clients with clients returning HTTP 400.
// Explicitly enable real HTTPS only within these network tests.
class RealHttpOverrides extends HttpOverrides {
  int clientsCreated = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    clientsCreated++;
    return super.createHttpClient(context);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final catalog = TenziAudioCatalog.instance;
  final downloads = TenziAudioDownloadService.instance;
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory root;
  late Directory folder;
  late TenziAudioTrack track;
  late File target;
  late File partial;

  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('tenzi_network_test_');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getApplicationSupportDirectory') {
        return root.path;
      }
      throw MissingPluginException(call.method);
    });
    await catalog.load();
    track = catalog.findTrack(1)!;
    await downloads.initialize();
    folder = Directory('${root.path}/tenzi_audio_downloads');
    target = File('${folder.path}/001.mp3');
    partial = File('${target.path}.part');
  });

  setUp(() async {
    await downloads.deleteTrack(track);
  });

  tearDownAll(() async {
    messenger.setMockMethodCallHandler(channel, null);
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  test(
    '01 - Real HTTPS download, progress, checksum and duplicate protection',
    () async {
      final overrides = RealHttpOverrides();
      final progressValues = <double>[];
      var sawActive = false;
      void listener() {
        if (downloads.isDownloading(track)) {
          sawActive = true;
        }
        final value = downloads.progress(track);
        if (value != null) {
          progressValues.add(value);
        }
      }

      downloads.addListener(listener);
      try {
        await HttpOverrides.runWithHttpOverrides(() async {
          await Future.wait<void>([
            downloads.download(track),
            downloads.download(track),
          ]);
        }, overrides);
      } finally {
        downloads.removeListener(listener);
      }

      expect(overrides.clientsCreated, inInclusiveRange(1, 2));
      expect(sawActive, isTrue);
      expect(progressValues, isNotEmpty);
      expect(progressValues.last, 1.0);
      for (var i = 0; i < progressValues.length; i++) {
        expect(progressValues[i], inInclusiveRange(0.0, 1.0));
        if (i > 0 && overrides.clientsCreated == 1) {
          expect(
            progressValues[i],
            greaterThanOrEqualTo(progressValues[i - 1]),
          );
        }
      }
      expect(downloads.isDownloading(track), isFalse);
      expect(downloads.progress(track), isNull);
      expect(downloads.isDownloaded(track), isTrue);
      expect(await partial.exists(), isFalse);
      final file = await downloads.localFile(track);
      expect(file, isNotNull);
      expect(await file!.length(), track.bytes);
      expect(await downloads.bytesForTrack(track), track.bytes);
      expect(
        (await sha256.bind(file.openRead()).first).toString(),
        track.sha256.toLowerCase(),
      );
      expect(await downloads.deleteTrack(track), isTrue);
      expect(await target.exists(), isFalse);
      expect(await downloads.localFile(track), isNull);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    '02 - Cancel after transfer starts and clean up partial file',
    () async {
      final overrides = RealHttpOverrides();
      var cancelled = false;
      void listener() {
        final progress = downloads.progress(track);
        if (!cancelled && progress != null && progress > 0 && progress < 1) {
          cancelled = true;
          downloads.cancel(track);
        }
      }

      downloads.addListener(listener);
      try {
        await HttpOverrides.runWithHttpOverrides(
          () => downloads.download(track),
          overrides,
        );
      } finally {
        downloads.removeListener(listener);
      }
      expect(
        cancelled,
        isTrue,
        reason: 'Must observe an in-progress network transfer.',
      );
      expect(downloads.isDownloading(track), isFalse);
      expect(downloads.isDownloaded(track), isFalse);
      expect(downloads.progress(track), isNull);
      expect(await partial.exists(), isFalse);
      expect(await target.exists(), isFalse);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
