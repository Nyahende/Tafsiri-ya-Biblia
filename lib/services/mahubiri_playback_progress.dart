import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/sermon.dart';

class MahubiriPlaybackEntry {
  const MahubiriPlaybackEntry({
    required this.sermon,
    required this.position,
    required this.duration,
    required this.updatedAt,
  });

  final Sermon sermon;
  final Duration position;
  final Duration duration;
  final DateTime updatedAt;

  double get fraction => (position.inMilliseconds / duration.inMilliseconds)
      .clamp(0.0, 1.0)
      .toDouble();

  Map<String, dynamic> toJson() => {
    'sermon': sermon.toPreviewJson(),
    'position_ms': position.inMilliseconds,
    'duration_ms': duration.inMilliseconds,
    'updated_at': updatedAt.toIso8601String(),
  };

  static MahubiriPlaybackEntry? fromJson(Object? data) {
    if (data is! Map) return null;
    try {
      final sermon = Sermon.fromJson(
        Map<String, dynamic>.from(data['sermon'] as Map),
      );
      final position = data['position_ms'];
      final duration = data['duration_ms'];
      final updated = DateTime.tryParse(data['updated_at'] as String? ?? '');
      if (position is! int ||
          duration is! int ||
          position <= 0 ||
          duration <= 0 ||
          position >= duration ||
          updated == null) {
        return null;
      }
      return MahubiriPlaybackEntry(
        sermon: sermon,
        position: Duration(milliseconds: position),
        duration: Duration(milliseconds: duration),
        updatedAt: updated,
      );
    } catch (_) {
      return null;
    }
  }
}

/// A separate, device-local checkpoint store. Existing history stays intact.
/// The player is the authority for duration and current playback position.
abstract final class MahubiriPlaybackProgress {
  static const _key = 'mahubiri_playback_progress_v1';
  static const _limit = 30;
  static Future<void> _tail = Future<void>.value();

  static List<MahubiriPlaybackEntry> _read(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_key);
      if (raw == null) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final seen = <String>{};
      return decoded
          .map(MahubiriPlaybackEntry.fromJson)
          .whereType<MahubiriPlaybackEntry>()
          .where((entry) => seen.add(entry.sermon.id))
          .take(_limit)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<MahubiriPlaybackEntry>> entries() async {
    await _tail;
    return _read(await SharedPreferences.getInstance());
  }

  static Future<MahubiriPlaybackEntry?> entry(String id) async {
    for (final row in await entries()) {
      if (row.sermon.id == id) return row;
    }
    return null;
  }

  static Future<void> _write(Future<void> Function() action) {
    final operation = _tail.then((_) => action());
    _tail = operation.catchError((Object _) {});
    return operation;
  }

  static Future<void> save(
    Sermon sermon,
    Duration position,
    Duration duration, {
    bool completed = false,
  }) => _write(() async {
    if (duration <= Duration.zero) return;
    final prefs = await SharedPreferences.getInstance();
    final existing = _read(prefs)
      ..removeWhere((row) => row.sermon.id == sermon.id);
    if (!completed && position > Duration.zero && position < duration) {
      existing.insert(
        0,
        MahubiriPlaybackEntry(
          sermon: sermon,
          position: position,
          duration: duration,
          updatedAt: DateTime.now(),
        ),
      );
    }
    if (!await prefs.setString(
      _key,
      jsonEncode(existing.take(_limit).map((row) => row.toJson()).toList()),
    )) {
      throw StateError('Unable to save playback progress');
    }
  });

  static Future<void> remove(String id) => _write(() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = _read(prefs)..removeWhere((row) => row.sermon.id == id);
    if (!await prefs.setString(
      _key,
      jsonEncode(existing.map((row) => row.toJson()).toList()),
    )) {
      throw StateError('Unable to delete playback progress');
    }
  });
}
