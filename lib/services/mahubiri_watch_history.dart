import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Device-local list of videos whose playback was started successfully.
/// Never stores credentials, signed playback URLs or video provider IDs.
class MahubiriWatchEntry {
  const MahubiriWatchEntry({
    required this.id,
    required this.title,
    required this.watchedAt,
  });

  final String id;
  final String title;
  final DateTime watchedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'watchedAt': watchedAt.toIso8601String(),
  };

  static MahubiriWatchEntry? fromJson(Object? value) {
    if (value is! Map) return null;
    final id = value['id'];
    final title = value['title'];
    final date = value['watchedAt'];
    if (id is! String ||
        !RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(id) ||
        title is! String ||
        title.trim().isEmpty ||
        date is! String) {
      return null;
    }
    final watchedAt = DateTime.tryParse(date);
    return watchedAt == null
        ? null
        : MahubiriWatchEntry(id: id, title: title, watchedAt: watchedAt);
  }
}

abstract final class MahubiriWatchHistory {
  static const _key = 'mahubiri_watch_history_v1';
  static const _limit = 30;
  static Future<void> _tail = Future<void>.value();

  static Future<void> _write(Future<void> Function() action) {
    final operation = _tail.then((_) => action());
    _tail = operation.catchError((Object _) {});
    return operation;
  }

  static List<MahubiriWatchEntry> _read(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final ids = <String>{};
      return decoded
          .map(MahubiriWatchEntry.fromJson)
          .whereType<MahubiriWatchEntry>()
          .where((entry) => ids.add(entry.id))
          .take(_limit)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<MahubiriWatchEntry>> entries() async {
    await _tail;
    return _read(await SharedPreferences.getInstance());
  }

  static Future<void> record(String id, String title) => _write(() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = _read(prefs)..removeWhere((entry) => entry.id == id);
    final updated = [
      MahubiriWatchEntry(id: id, title: title, watchedAt: DateTime.now()),
      ...existing,
    ].take(_limit);
    if (!await prefs.setString(
      _key,
      jsonEncode(updated.map((entry) => entry.toJson()).toList()),
    )) {
      throw StateError('Could not save watch history');
    }
  });

  static Future<void> clear() => _write(() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(_key)) {
      throw StateError('Could not clear watch history');
    }
  });
}
