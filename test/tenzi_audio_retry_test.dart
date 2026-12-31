import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/services/tenzi_audio_catalog.dart';
import 'package:jifunzebiblia/services/tenzi_audio_download_service.dart';

class _StalledClient implements HttpClient {
  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    throw TimeoutException('Simulated network interruption');
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StalledOverrides extends HttpOverrides {
  int clients = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    clients++;
    return _StalledClient();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final downloads = TenziAudioDownloadService.instance;
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory root;
  late TenziAudioTrack track;
  late File target;

  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('tenzi_retry_');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getApplicationSupportDirectory') return root.path;
      throw MissingPluginException(call.method);
    });
    await TenziAudioCatalog.instance.load();
    track = TenziAudioCatalog.instance.findTrack(1)!;
    await downloads.initialize();
    target = File('${root.path}/tenzi_audio_downloads/001.mp3');
  });

  tearDownAll(() async {
    messenger.setMockMethodCallHandler(channel, null);
    await root.delete(recursive: true);
  });

  test(
    'Stalled transfer retries once, duplicate tap does not start another',
    () async {
      final overrides = _StalledOverrides();
      await expectLater(
        HttpOverrides.runWithHttpOverrides(
          () => Future.wait<void>([
            downloads.download(track),
            downloads.download(track),
          ]),
          overrides,
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(overrides.clients, 2);
      expect(downloads.isDownloading(track), isFalse);
      expect(downloads.isDownloaded(track), isFalse);
      expect(await target.exists(), isFalse);
      expect(await File('${target.path}.part').exists(), isFalse);
    },
  );

  test(
    'Cancellation during retry delay stops the next network request',
    () async {
      final overrides = _StalledOverrides();
      void cancelRetry() {
        if (downloads.isDownloading(track) && downloads.progress(track) == 0) {
          downloads.cancel(track);
        }
      }

      downloads.addListener(cancelRetry);
      try {
        await HttpOverrides.runWithHttpOverrides(
          () => downloads.download(track),
          overrides,
        );
      } finally {
        downloads.removeListener(cancelRetry);
      }
      expect(overrides.clients, 1);
      expect(downloads.isDownloading(track), isFalse);
      expect(downloads.isDownloaded(track), isFalse);
      expect(await File('${target.path}.part').exists(), isFalse);
    },
  );
}
