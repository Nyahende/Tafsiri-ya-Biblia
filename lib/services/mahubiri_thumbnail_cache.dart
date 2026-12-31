import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

/// Cache only public JPEG, PNG or WebP covers. The server still controls access
/// to playback. An unavailable/evicted local cache never blocks browsing.
abstract final class MahubiriThumbnailCache {
  static const _maxBytes = 2 * 1024 * 1024;
  static const _maxFiles = 64;
  static const _freshness = Duration(hours: 6);
  static final _memory = <String, (Uint8List, DateTime)>{};
  static final _pending = <String, Future<Uint8List?>>{};
  static Future<Directory>? _folder;

  static Future<Directory> _directory() async {
    final root = await getTemporaryDirectory().timeout(
      const Duration(seconds: 2),
    );
    final dir = Directory(
      '${root.path}${Platform.pathSeparator}mahubiri_covers_v1',
    );
    await dir.create(recursive: true);
    return dir;
  }

  static Future<File> _file(String key) async {
    final dir = await (_folder ??= _directory());
    final digest = sha256.convert(key.codeUnits).toString();
    return File('${dir.path}${Platform.pathSeparator}$digest.jpg');
  }

  static Uint8List? peek(Uri uri) => _memory[uri.toString()]?.$1;

  static void _remember(String key, Uint8List bytes, DateTime at) {
    _memory.remove(key);
    _memory[key] = (bytes, at);
    while (_memory.length > 24) {
      _memory.remove(_memory.keys.first);
    }
  }

  static bool _image(Uint8List bytes) {
    if (bytes.length < 12 || bytes.length > _maxBytes) {
      return false;
    }
    // CDN transformations and legal trailing JPEG bytes must not discard
    // valid artwork. Reject HTML/JSON/error bodies instead.
    return (bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) ||
        (bytes[0] == 0x89 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x4e &&
            bytes[3] == 0x47 &&
            bytes[4] == 0x0d &&
            bytes[5] == 0x0a &&
            bytes[6] == 0x1a &&
            bytes[7] == 0x0a) ||
        (bytes[0] == 0x52 &&
            bytes[1] == 0x49 &&
            bytes[2] == 0x46 &&
            bytes[3] == 0x46 &&
            bytes[8] == 0x57 &&
            bytes[9] == 0x45 &&
            bytes[10] == 0x42 &&
            bytes[11] == 0x50);
  }

  static bool _validUri(Uri uri) =>
      (uri.scheme == 'https' ||
          (uri.scheme == 'http' &&
              const {
                'localhost',
                '127.0.0.1',
                '10.0.2.2',
              }.contains(uri.host))) &&
      uri.userInfo.isEmpty &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      RegExp(
        r'^/api/v1/mahubiri/sermons/[0-9a-fA-F-]{36}/thumbnail/$',
      ).hasMatch(uri.path);

  /// Cached bytes first, remote response later only when necessary. No layout
  /// jump or blanking when a cached cover is refreshed.
  static Stream<Uint8List?> watch(Uri uri) async* {
    if (!_validUri(uri)) {
      yield null;
      return;
    }
    final key = uri.toString();
    var cached = _memory[key];
    if (cached == null) {
      try {
        final file = await _file(key);
        if (await file.exists() && await file.length() <= _maxBytes) {
          final bytes = await file.readAsBytes();
          if (_image(bytes)) {
            cached = (bytes, await file.lastModified());
            _remember(key, bytes, cached.$2);
          }
        }
      } catch (_) {
        _folder = null;
      }
    }
    if (cached != null) {
      yield cached.$1;
      if (DateTime.now().difference(cached.$2) < _freshness) return;
    }
    final future = _pending.putIfAbsent(key, () => _download(uri));
    Uint8List? bytes;
    try {
      bytes = await future;
    } finally {
      if (identical(_pending[key], future)) _pending.remove(key);
    }
    if (bytes != null) {
      yield bytes;
    } else if (cached == null || !_memory.containsKey(key)) {
      yield null;
    }
  }

  static Future<void> warm(Uri uri) async {
    await for (final _ in watch(uri)) {
      // Consume the stream so the next screen can use local bytes.
    }
  }

  static Future<Uint8List?> _download(Uri uri) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 12));
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, '*/*');
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode == 404 || response.statusCode == 410) {
        _memory.remove(uri.toString());
        try {
          final file = await _file(uri.toString());
          if (await file.exists()) await file.delete();
        } catch (_) {}
        return null;
      }
      if (response.statusCode != 200 || response.contentLength > _maxBytes) {
        return null;
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(const Duration(seconds: 12))) {
        if (builder.length + chunk.length > _maxBytes) return null;
        builder.add(chunk);
      }
      final bytes = builder.takeBytes();
      if (!_image(bytes)) return null;
      final key = uri.toString();
      _remember(key, bytes, DateTime.now());
      // Paint as soon as bytes arrive; do not wait for disk flush or pruning.
      unawaited(_writeDisk(key, bytes));
      return bytes;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> _writeDisk(String key, Uint8List bytes) async {
    try {
      final file = await _file(key);
      final temp = File('${file.path}.tmp');
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(file.path);
      await _prune(file.parent);
    } catch (_) {
      _folder = null;
    }
  }

  static Future<void> _prune(Directory dir) async {
    try {
      final files = await dir
          .list()
          .where((f) => f is File && f.path.endsWith('.jpg'))
          .cast<File>()
          .toList();
      if (files.length <= _maxFiles) return;
      final dates = <String, DateTime>{};
      for (final file in files) {
        dates[file.path] = await file.lastModified();
      }
      files.sort((a, b) => dates[b.path]!.compareTo(dates[a.path]!));
      for (final file in files.skip(_maxFiles)) {
        try {
          await file.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }
}
