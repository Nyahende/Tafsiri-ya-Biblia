import 'mahubiri_account_service.dart';

/// Short-lived, in-memory previews of publicly visible top-level comments.
/// No account ownership flags, credentials or private responses are cached.
abstract final class MahubiriCommentPreview {
  static final _caches = Expando<_PublicComments>();
  static _PublicComments _for(MahubiriAccountService service) =>
      _caches[service] ??= _PublicComments(service);

  static Map<String, dynamic>? peek(
    MahubiriAccountService service,
    String id,
  ) => _for(service).peek(id);

  static Future<void> warm(MahubiriAccountService service, String id) async {
    try {
      if (_for(service).peek(id) == null) {
        await _for(service).fetch(id);
      }
    } catch (_) {
      // Comments screen always has its regular network/retry path.
    }
  }

  static Future<Map<String, dynamic>> fetch(
    MahubiriAccountService service,
    String id,
  ) => _for(service).fetch(id);

  static void invalidate(MahubiriAccountService service, String id) =>
      _for(service).invalidate(id);
}

class _PublicComments {
  _PublicComments(this.service);
  final MahubiriAccountService service;
  final _entries = <String, (DateTime, Map<String, dynamic>)>{};
  final _pending = <String, Future<Map<String, dynamic>>>{};
  final _generations = <String, Object>{};

  Map<String, dynamic> _copy(Map<String, dynamic> data) => {
    'count': data['count'],
    'comment_count': data['comment_count'],
    'next': data['next'],
    'results': (data['results'] as List).map((row) {
      final value = Map<String, dynamic>.from(row as Map);
      value['mine'] = false;
      return value;
    }).toList(),
  };

  Map<String, dynamic>? peek(String id) {
    final entry = _entries[id];
    if (entry == null ||
        DateTime.now().difference(entry.$1) > const Duration(seconds: 30)) {
      return null;
    }
    return _copy(entry.$2);
  }

  void invalidate(String id) {
    _entries.remove(id);
    _pending.remove(id);
    _generations.remove(id);
  }

  Future<Map<String, dynamic>> fetch(String id) async {
    final existing = _pending[id];
    if (existing != null) {
      return _copy(await existing);
    }
    final generation = Object();
    _generations[id] = generation;
    final future = service.publicRequest(
      '/api/v1/mahubiri/sermons/$id/comments/',
      query: {'page': '1', 'threaded': '1'},
    );
    _pending[id] = future;
    try {
      final data = _copy(await future);
      if (identical(_generations[id], generation)) {
        _entries.remove(id);
        _entries[id] = (DateTime.now(), data);
        while (_entries.length > 8) {
          _entries.remove(_entries.keys.first);
        }
      }
      return _copy(data);
    } finally {
      if (identical(_pending[id], future)) {
        _pending.remove(id);
        _generations.remove(id);
      }
    }
  }
}
