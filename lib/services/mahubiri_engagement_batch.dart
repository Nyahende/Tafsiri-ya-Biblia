import 'dart:async';

import 'mahubiri_account_service.dart';

/// Coalesce adjacent panels into one request. Never share authenticated
/// responses across account services or identities, and never persist them.
abstract final class MahubiriEngagementBatch {
  static final _queues = Expando<_Queue>();

  static Future<Map<String, dynamic>> read(
    MahubiriAccountService service,
    String sermonId,
  ) {
    final queue = _queues[service] ??= _Queue(service);
    return queue.read(sermonId);
  }
}

class _Queue {
  _Queue(this.service);
  final MahubiriAccountService service;
  final _groups = <int?, Map<String, List<Completer<Map<String, dynamic>>>>>{};
  Timer? _timer;

  Future<Map<String, dynamic>> read(String id) {
    final result = Completer<Map<String, dynamic>>();
    final group = _groups.putIfAbsent(service.user?.id, () => {});
    group.putIfAbsent(id, () => []).add(result);
    _timer ??= Timer(const Duration(milliseconds: 16), _flush);
    return result.future;
  }

  void _flush() {
    _timer = null;
    final groups = Map.of(_groups);
    _groups.clear();
    for (final group in groups.entries) {
      final ids = group.value.keys.toList();
      for (var start = 0; start < ids.length; start += 50) {
        final chunk = ids.skip(start).take(50).toList();
        unawaited(_send(group.key, chunk, group.value));
      }
    }
  }

  Future<void> _send(
    int? account,
    List<String> ids,
    Map<String, List<Completer<Map<String, dynamic>>>> waiting,
  ) async {
    try {
      if (service.user?.id != account) {
        throw StateError('Account changed before engagement request');
      }
      const path = '/api/v1/mahubiri/engagement/batch/';
      final query = {'ids': ids.join(',')};
      final response = account == null
          ? await service.publicRequest(path, query: query)
          : await service.privateRequest('GET', path, query: query);
      if (service.user?.id != account) {
        throw StateError('Account changed during engagement request');
      }
      final results = response['results'];
      if (results is! Map) {
        throw const FormatException('Invalid engagement response');
      }
      for (final id in ids) {
        final row = results[id];
        for (final completer in waiting[id]!) {
          if (row is Map<String, dynamic>) {
            completer.complete(row);
          } else {
            completer.completeError(
              const AccountException('Mahubiri hayapatikani.', status: 404),
            );
          }
        }
      }
    } catch (error, stack) {
      for (final id in ids) {
        for (final completer in waiting[id]!) {
          if (!completer.isCompleted) {
            completer.completeError(error, stack);
          }
        }
      }
    }
  }
}
