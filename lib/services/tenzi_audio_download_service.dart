import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'tenzi_audio_catalog.dart';

/// Downloads hymns into private storage, independently of Bible downloads.
class TenziAudioDownloadService extends ChangeNotifier {
  TenziAudioDownloadService._();

  static final instance = TenziAudioDownloadService._();
  final _catalog = TenziAudioCatalog.instance;
  final _downloaded = <int>{};
  final _progress = <int, double?>{};
  final _clients = <int, HttpClient>{};
  final _cancelled = <int>{};
  final _deleting = <int>{};
  Directory? _folder;
  Future<void>? _initializing;

  bool isDownloaded(TenziAudioTrack track) =>
      _downloaded.contains(track.number);
  bool isDownloading(TenziAudioTrack track) =>
      _progress.containsKey(track.number);
  double? progress(TenziAudioTrack track) => _progress[track.number];
  int get downloadedCount => _downloaded.length;

  Future<void> initialize() => _initializing ??= _initialize().catchError((
    Object error,
    StackTrace stack,
  ) {
    _initializing = null;
    Error.throwWithStackTrace(error, stack);
  });

  Future<void> _initialize() async {
    await _catalog.load();
    final root = await getApplicationSupportDirectory();
    final folder = Directory(
      '${root.path}${Platform.pathSeparator}tenzi_audio_downloads',
    );
    await folder.create(recursive: true);
    _folder = folder;
    _downloaded.clear();
    // Discard incomplete files left after an interrupted app session.
    await for (final entity in folder.list(followLinks: false)) {
      if (entity is File &&
          RegExp(
            r'^\d{3}\.mp3\.part$',
          ).hasMatch(entity.uri.pathSegments.last)) {
        await entity.delete();
      }
    }
    for (final track in _catalog.tracks) {
      final file = _target(track);
      if (await _valid(file, track)) _downloaded.add(track.number);
    }
    notifyListeners();
  }

  File _target(TenziAudioTrack track) => File(
    '${_folder!.path}${Platform.pathSeparator}${track.number.toString().padLeft(3, '0')}.mp3',
  );

  Future<bool> _valid(File file, TenziAudioTrack track) async {
    if (!await file.exists() || await file.length() != track.bytes) {
      return false;
    }
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase() == track.sha256.toLowerCase();
  }

  Future<File?> localFile(TenziAudioTrack track) async {
    await initialize();
    if (_deleting.contains(track.number) || isDownloading(track)) return null;
    final file = _target(track);
    final valid =
        isDownloaded(track) &&
        await file.exists() &&
        await file.length() == track.bytes;
    if (valid) return file;
    if (_downloaded.remove(track.number)) notifyListeners();
    return null;
  }

  Future<int> bytesForTrack(TenziAudioTrack track) async =>
      (await localFile(track))?.length() ?? 0;

  Future<bool> deleteTrack(TenziAudioTrack track) async {
    await initialize();
    final key = track.number;
    if (isDownloading(track) || !_deleting.add(key)) return false;
    try {
      final file = _target(track);
      if (await file.exists()) await file.delete();
      _downloaded.remove(key);
      return true;
    } finally {
      _deleting.remove(key);
      notifyListeners();
    }
  }

  /// Caller must protect the currently loaded track from deletion.
  Future<void> download(TenziAudioTrack track) async {
    await initialize();
    final key = track.number;
    final canonical = _catalog.findTrack(key);
    if (canonical == null ||
        canonical.sha256 != track.sha256 ||
        canonical.remotePath != track.remotePath ||
        canonical.bytes != track.bytes) {
      throw ArgumentError('Track is not in the audio catalogue.');
    }
    if (isDownloading(track) || _deleting.contains(key)) return;
    // Reserve synchronously before any further await.
    _progress[key] = null;
    _cancelled.remove(key);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 25);
    _clients[key] = client;
    final target = _target(track);
    final partial = File('${target.path}.part');
    IOSink? sink;
    notifyListeners();
    try {
      if (await _valid(target, track)) {
        _downloaded.add(key);
        return;
      }
      _downloaded.remove(key);
      _checkCancelled(key);
      if (await partial.exists()) await partial.delete();
      final uri = Uri.parse(track.audioUrl);
      if (uri.scheme != 'https') throw const FormatException('HTTPS required');
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 30));
      request.followRedirects = false;
      final response = await request.close().timeout(
        const Duration(seconds: 30),
      );
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      final type = response.headers.contentType?.mimeType;
      if (type != null &&
          !const {
            'audio/mpeg',
            'audio/mp3',
            'application/octet-stream',
            'binary/octet-stream',
          }.contains(type)) {
        throw const FormatException('Server did not return an MP3');
      }
      if (response.contentLength >= 0 &&
          response.contentLength != track.bytes) {
        throw const FormatException('Unexpected recording size');
      }
      sink = partial.openWrite();
      var received = 0;
      var lastPercent = -1;
      await for (final chunk in response.timeout(const Duration(seconds: 30))) {
        _checkCancelled(key);
        received += chunk.length;
        if (received > track.bytes) {
          throw const FormatException('Recording exceeds expected size');
        }
        sink.add(chunk);
        final percent = received * 100 ~/ track.bytes;
        if (percent != lastPercent) {
          lastPercent = percent;
          _progress[key] = received / track.bytes;
          notifyListeners();
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      _checkCancelled(key);
      if (!await _valid(partial, track)) {
        throw const FormatException('Recording checksum or size mismatch');
      }
      _checkCancelled(key);
      // Only verified files receive the final extension.
      if (await target.exists()) await target.delete();
      _checkCancelled(key);
      await partial.rename(target.path);
      _downloaded.add(key);
    } catch (_) {
      if (!_cancelled.contains(key)) rethrow;
    } finally {
      client.close(force: true);
      try {
        await sink?.close();
      } finally {
        try {
          if (await partial.exists()) await partial.delete();
        } finally {
          _clients.remove(key);
          _cancelled.remove(key);
          _progress.remove(key);
          notifyListeners();
        }
      }
    }
  }

  void _checkCancelled(int key) {
    if (_cancelled.contains(key)) throw StateError('Download cancelled');
  }

  void cancel(TenziAudioTrack track) {
    if (!isDownloading(track)) return;
    _cancelled.add(track.number);
    _clients[track.number]?.close(force: true);
  }
}
