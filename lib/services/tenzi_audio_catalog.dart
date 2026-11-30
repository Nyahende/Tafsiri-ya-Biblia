import 'dart:convert';

import 'package:flutter/services.dart';

const String tenziAudioBaseUrl = 'https://audio.jifunzebiblia.co.tz';

const String _tenziAudioManifestAssetPath =
    'assets/data/tenzi_audio_manifest.json';

/// Represents an available hymn audio recording.
class TenziAudioTrack {
  const TenziAudioTrack({
    required this.number,
    required this.remotePath,
    required this.bytes,
    required this.sha256,
    this.durationMs,
  });

  final int number;
  final String remotePath;
  final int bytes;
  final String sha256;
  final int? durationMs;

  String get mediaId => 'tenzi|$number';

  String get audioUrl => '$tenziAudioBaseUrl/$remotePath';

  Duration? get duration =>
      durationMs == null ? null : Duration(milliseconds: durationMs!);
}

/// Loads and caches the local hymn audio manifest.
class TenziAudioCatalog {
  TenziAudioCatalog._();

  static final TenziAudioCatalog instance = TenziAudioCatalog._();

  Map<int, TenziAudioTrack> _tracks = {};

  bool _loaded = false;
  int _expectedHymns = 0;

  Future<void>? _loading;

  bool get isLoaded => _loaded;

  int get expectedHymns => _expectedHymns;

  int get availableHymns => _tracks.length;

  int get missingHymns => expectedHymns - availableHymns;

  List<TenziAudioTrack> get tracks => List.unmodifiable(_tracks.values);

  Future<void> load() {
    if (_loaded) return Future<void>.value();

    return _loading ??= _loadManifest();
  }

  Future<void> _loadManifest() async {
    try {
      final raw = await rootBundle.loadString(_tenziAudioManifestAssetPath);

      final decoded = jsonDecode(raw);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Muundo wa manifest ya Tenzi si sahihi.');
      }

      if (decoded['schemaVersion'] != 1 ||
          decoded['format'] != 'mp3' ||
          decoded['language'] != 'sw' ||
          decoded['audioVersion'] != 'v1') {
        throw const FormatException('Toleo la manifest halitumiki.');
      }

      final expected = decoded['expectedHymns'];
      final available = decoded['availableHymns'];
      final rawHymns = decoded['hymns'];

      if (expected is! int ||
          expected < 1 ||
          available is! int ||
          available < 0 ||
          available > expected ||
          rawHymns is! List) {
        throw const FormatException('Taarifa za sauti za Tenzi si sahihi.');
      }

      final parsed = <int, TenziAudioTrack>{};

      for (final item in rawHymns) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Taarifa ya wimbo si sahihi.');
        }

        final number = item['number'];
        final path = item['path'];
        final bytes = item['bytes'];
        final checksum = item['sha256'];
        final durationMs = item['durationMs'];

        if (number is! int ||
            number < 1 ||
            number > expected ||
            path is! String ||
            bytes is! int ||
            bytes < 1 ||
            checksum is! String ||
            !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(checksum) ||
            (durationMs != null && (durationMs is! int || durationMs <= 0))) {
          throw const FormatException('Taarifa ya rekodi ya sauti si sahihi.');
        }

        final padded = number.toString().padLeft(3, '0');

        if (path != 'v1/sw/tenzi/$padded.mp3') {
          throw FormatException('Njia ya sauti si sahihi: $number');
        }

        if (parsed.containsKey(number)) {
          throw FormatException('Namba ya wimbo imejirudia: $number');
        }

        parsed[number] = TenziAudioTrack(
          number: number,
          remotePath: path,
          bytes: bytes,
          sha256: checksum,
          durationMs: durationMs as int?,
        );
      }

      if (parsed.length != available) {
        throw const FormatException('Idadi ya rekodi za sauti hailingani.');
      }

      _tracks = Map.unmodifiable(parsed);
      _expectedHymns = expected;
      _loaded = true;
    } finally {
      _loading = null;
    }
  }

  TenziAudioTrack? findTrack(int number) {
    if (!_loaded) {
      throw StateError('TenziAudioCatalog has not been loaded.');
    }

    return _tracks[number];
  }

  bool hasAudio(int number) => findTrack(number) != null;

  TenziAudioTrack? findByMediaId(String mediaId) {
    final parts = mediaId.split('|');

    if (parts.length != 2 || parts.first != 'tenzi') {
      return null;
    }

    final number = int.tryParse(parts[1]);

    return number == null ? null : findTrack(number);
  }
}
