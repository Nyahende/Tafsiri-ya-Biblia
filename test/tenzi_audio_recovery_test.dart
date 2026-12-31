import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/services/tenzi_audio_catalog.dart';
import 'package:jifunzebiblia/services/tenzi_audio_download_service.dart';

class RealHttpOverrides extends HttpOverrides {}

class OfflineClient implements HttpClient {
  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    throw const SocketException('Simulated network failure');
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class OfflineOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => OfflineClient();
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
  late TenziAudioTrack corruptTrack;
  late File target;

  File fileFor(TenziAudioTrack item) =>
      File('${folder.path}/${item.number.toString().padLeft(3, '0')}.mp3');

  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('tenzi_recovery_test_');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getApplicationSupportDirectory') return root.path;
      throw MissingPluginException(call.method);
    });
    await catalog.load();
    track = catalog.findTrack(1)!;
    corruptTrack = catalog.findTrack(66)!;
    folder = await Directory('${root.path}/tenzi_audio_downloads').create();
    target = fileFor(track);
    // Seed a verified recording before the service initializes, as if a
    // previous app session had downloaded it.
    await HttpOverrides.runWithHttpOverrides(() async {
      for (var attempt = 1; attempt <= 2; attempt++) {
        final client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 25);
        try {
          final request = await client
              .getUrl(Uri.parse(track.audioUrl))
              .timeout(const Duration(seconds: 30));
          final response = await request.close().timeout(
            const Duration(seconds: 30),
          );
          expect(response.statusCode, HttpStatus.ok);
          final sink = target.openWrite();
          try {
            await for (final chunk in response.timeout(
              const Duration(seconds: 30),
            )) {
              sink.add(chunk);
            }
            await sink.flush();
          } finally {
            await sink.close();
          }
          if (await target.length() != track.bytes) {
            throw const HttpException('Incomplete seed response');
          }
          return;
        } catch (error) {
          if (attempt == 2 ||
              (error is! TimeoutException &&
                  error is! SocketException &&
                  error is! HttpException)) {
            rethrow;
          }
        } finally {
          client.close(force: true);
        }
        if (await target.exists()) await target.delete();
      }
    }, RealHttpOverrides());
    expect(await target.length(), track.bytes);
    expect(
      (await sha256.bind(target.openRead()).first).toString(),
      track.sha256.toLowerCase(),
    );
    // Correct length but wrong content: size alone must not be enough.
    final handle = await fileFor(corruptTrack).open(mode: FileMode.write);
    try {
      await handle.truncate(corruptTrack.bytes);
    } finally {
      await handle.close();
    }
    await downloads.initialize();
  });

  tearDownAll(() async {
    messenger.setMockMethodCallHandler(channel, null);
    if (await root.exists()) await root.delete(recursive: true);
  });

  test(
    '01 - Fresh service initialization recovers a verified recording',
    () async {
      expect(downloads.isDownloaded(track), isTrue);
      expect(downloads.downloadedCount, 1);
      final local = await downloads.localFile(track);
      expect(local, isNotNull);
      expect(
        await FileSystemEntity.identical(local!.path, target.path),
        isTrue,
        reason: 'Recovered recording must refer to the seeded file.',
      );
      expect(await downloads.bytesForTrack(track), track.bytes);
    },
  );

  test('02 - Same-length corrupt file is rejected at initialization', () async {
    expect(await fileFor(corruptTrack).length(), corruptTrack.bytes);
    expect(downloads.isDownloaded(corruptTrack), isFalse);
    expect(await downloads.localFile(corruptTrack), isNull);
    expect(await downloads.deleteTrack(corruptTrack), isTrue);
  });

  test(
    '03 - Network failure clears state and does not affect recovered file',
    () async {
      await expectLater(
        HttpOverrides.runWithHttpOverrides(
          () => downloads.download(corruptTrack),
          OfflineOverrides(),
        ),
        throwsA(isA<SocketException>()),
      );
      expect(downloads.isDownloading(corruptTrack), isFalse);
      expect(downloads.progress(corruptTrack), isNull);
      expect(downloads.isDownloaded(corruptTrack), isFalse);
      expect(await fileFor(corruptTrack).exists(), isFalse);
      expect(
        await File('${fileFor(corruptTrack).path}.part').exists(),
        isFalse,
      );
      expect(await downloads.localFile(track), isNotNull);
    },
  );

  test(
    '04 - Download succeeds after network is restored',
    () async {
      await HttpOverrides.runWithHttpOverrides(
        () => downloads.download(corruptTrack),
        RealHttpOverrides(),
      );
      expect(downloads.isDownloaded(corruptTrack), isTrue);
      final local = await downloads.localFile(corruptTrack);
      expect(local, isNotNull);
      expect(
        (await sha256.bind(local!.openRead()).first).toString(),
        corruptTrack.sha256.toLowerCase(),
      );
      expect(downloads.downloadedCount, 2);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
