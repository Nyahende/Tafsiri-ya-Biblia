import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/sermon.dart';
import '../models/mahubiri_series.dart';
import 'mahubiri_catalog_cache.dart';
import 'mahubiri_thumbnail_cache.dart';

class MahubiriException implements Exception {
  const MahubiriException(this.message, {this.status});
  final int? status;
  final String message;
  @override
  String toString() => message;
}

/// Anonymous catalog; credentials and Stream tokens never belong in this client.
/// Build with --dart-define=MAHUBIRI_API_BASE=https://your-backend.example
class MahubiriApi {
  MahubiriApi({String? baseUrl})
    : _configuredBase =
          baseUrl ?? const String.fromEnvironment('MAHUBIRI_API_BASE');

  final String _configuredBase;
  static const _timeout = Duration(seconds: 20);

  Uri get _origin {
    final value = Uri.tryParse(_configuredBase.trim());
    if (value == null ||
        value.host.isEmpty ||
        value.userInfo.isNotEmpty ||
        value.hasQuery ||
        value.hasFragment ||
        (value.path.isNotEmpty && value.path != '/') ||
        (value.scheme != 'https' && !(kDebugMode && value.scheme == 'http'))) {
      throw const MahubiriException('Huduma ya Mahubiri bado haijasanidiwa.');
    }
    return value.replace(path: '');
  }

  Uri _endpoint(String path, [Map<String, String>? query]) {
    return _origin.replace(
      path: '/api/v1/mahubiri/sermons/$path',
      queryParameters: query,
    );
  }

  Uri thumbnailUri(Sermon sermon) => _endpoint('${sermon.id}/thumbnail/');

  static final _pending = <String, Future<Map<String, dynamic>>>{};

  Future<Map<String, dynamic>> _publicGet(Uri uri) async {
    final key = uri.toString();
    final future = _pending.putIfAbsent(key, () => _get(uri));
    try {
      return await future;
    } finally {
      if (identical(_pending[key], future)) _pending.remove(key);
    }
  }

  Future<T?> _cached<T>(
    Uri Function() endpoint,
    T Function(Map<String, dynamic>) parse,
  ) async {
    try {
      final json = await MahubiriCatalogCache.read(endpoint().toString());
      return json == null ? null : parse(json);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _sermonPage(SermonPage page) => {
    'results': page.items.map((row) => row.toPreviewJson()).toList(),
    'next': page.hasMore ? 'more' : null,
  };

  Map<String, dynamic> _seriesPage(MahubiriSeriesPage page) => {
    'results': page.items.map((row) => row.toPreviewJson()).toList(),
    'next': page.hasMore ? 'more' : null,
  };

  Uri _seriesUri(String query, int page) => _origin.replace(
    path: '/api/v1/mahubiri/series/',
    queryParameters: {
      'page': '$page',
      if (query.trim().isNotEmpty) 'q': query.trim(),
    },
  );

  Uri _standaloneUri(String query, int page) => _endpoint('', {
    'page': '$page',
    'standalone': '1',
    if (query.trim().isNotEmpty) 'q': query.trim(),
  });

  Uri _episodesUri(String seriesId, int page) {
    if (!RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(seriesId)) {
      throw const MahubiriException('Mfululizo haupatikani.');
    }
    return _origin.replace(
      path: '/api/v1/mahubiri/series/$seriesId/episodes/',
      queryParameters: {'page': '$page'},
    );
  }

  Uri _latestUri() => _endpoint('', {'page': '1', 'page_size': '1'});

  Future<SermonPage> catalog({String query = '', int page = 1}) async =>
      SermonPage.fromJson(
        await _publicGet(
          _endpoint('', {
            'page': '$page',
            if (query.trim().isNotEmpty) 'q': query.trim(),
          }),
        ),
      );

  Future<MahubiriSeriesPage> seriesCatalog({
    String query = '',
    int page = 1,
  }) async {
    final uri = _seriesUri(query, page);
    final result = MahubiriSeriesPage.fromJson(await _publicGet(uri));
    if (query.trim().isEmpty && page == 1) {
      unawaited(
        MahubiriCatalogCache.write(uri.toString(), _seriesPage(result)),
      );
    }
    return result;
  }

  Future<SermonPage> standaloneCatalog({
    String query = '',
    int page = 1,
  }) async {
    final uri = _standaloneUri(query, page);
    final result = SermonPage.fromJson(await _publicGet(uri));
    if (query.trim().isEmpty && page == 1) {
      unawaited(
        MahubiriCatalogCache.write(uri.toString(), _sermonPage(result)),
      );
    }
    return result;
  }

  Future<SermonPage> seriesEpisodes(String seriesId, {int page = 1}) async {
    final uri = _episodesUri(seriesId, page);
    final result = SermonPage.fromJson(await _publicGet(uri));
    if (page == 1) {
      unawaited(
        MahubiriCatalogCache.write(uri.toString(), _sermonPage(result)),
      );
    }
    return result;
  }

  Future<Sermon?> latestSermon() async {
    final uri = _latestUri();
    final result = SermonPage.fromJson(await _publicGet(uri));
    unawaited(MahubiriCatalogCache.write(uri.toString(), _sermonPage(result)));
    return result.items.isEmpty ? null : result.items.first;
  }

  Future<Sermon?> cachedLatestSermon() async {
    final page = await _cached(_latestUri, SermonPage.fromJson);
    return page == null || page.items.isEmpty ? null : page.items.first;
  }

  Future<MahubiriSeriesPage?> cachedSeriesCatalog() =>
      _cached(() => _seriesUri('', 1), MahubiriSeriesPage.fromJson);

  Future<SermonPage?> cachedStandaloneCatalog() =>
      _cached(() => _standaloneUri('', 1), SermonPage.fromJson);

  Future<SermonPage?> cachedSeriesEpisodes(String id) =>
      _cached(() => _episodesUri(id, 1), SermonPage.fromJson);

  Future<Sermon> detail(String id) async =>
      Sermon.fromJson(await _publicGet(_endpoint('$id/')));

  Future<void> warmCover(Sermon? sermon) async {
    if (sermon == null || !sermon.hasThumbnail) return;
    try {
      await MahubiriThumbnailCache.warm(thumbnailUri(sermon));
    } catch (_) {}
  }

  /// Start immediately during the existing splash animation. Never await this
  /// to open the Bible app. In-flight requests are shared with the home/feed.
  Future<void> warmHome() async {
    await Future.wait<void>([
      () async {
        try {
          await warmCover(await cachedLatestSermon());
        } catch (_) {}
      }(),
      () async {
        try {
          await warmCover(await latestSermon());
        } catch (_) {}
      }(),
      () async {
        try {
          final series = await seriesCatalog();
          await Future.wait<void>([
            ...series.items.take(4).map((row) => warmCover(row.cover)),
            for (final row in series.items.take(2))
              () async {
                try {
                  final episodes = await seriesEpisodes(row.id);
                  await Future.wait(episodes.items.take(3).map(warmCover));
                } catch (_) {}
              }(),
          ]);
        } catch (_) {}
      }(),
      () async {
        try {
          final sermons = await standaloneCatalog();
          await Future.wait(sermons.items.take(2).map(warmCover));
        } catch (_) {}
      }(),
    ]);
  }

  Future<Uri> playback(String id) async {
    final json = await _get(_endpoint('$id/playback/'));
    final raw = json['hls_url'];
    final url = raw is String ? Uri.tryParse(raw) : null;
    if (url == null ||
        url.scheme != 'https' ||
        url.userInfo.isNotEmpty ||
        !url.host.endsWith('.cloudflarestream.com') ||
        !url.path.endsWith('/manifest/video.m3u8')) {
      throw const MahubiriException('Kiungo cha video hakipatikani.');
    }
    return url;
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(uri).timeout(_timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(_timeout);
      if (response.statusCode == 404) {
        throw const MahubiriException(
          'Mahubiri hayapatikani kwa sasa.',
          status: 404,
        );
      }
      if (response.statusCode == 429) {
        throw const MahubiriException('Subiri kidogo kisha jaribu tena.');
      }
      if (response.statusCode != 200) {
        throw const MahubiriException(
          'Huduma ya Mahubiri haipatikani kwa sasa.',
        );
      }
      final body = await utf8.decoder.bind(response).join().timeout(_timeout);
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic>) {
        throw const FormatException('Invalid response');
      }
      return json;
    } on MahubiriException {
      rethrow;
    } catch (_) {
      // Avoid leaking URLs, signed playback tokens or internal error details.
      throw const MahubiriException(
        'Imeshindikana kuunganisha. Angalia intaneti na ujaribu tena.',
      );
    } finally {
      client.close(force: true);
    }
  }
}
