import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Bounded, device-local PUBLIC metadata cache. No auth or playback responses.
abstract final class MahubiriCatalogCache {
  static const _prefix = 'mahubiri_public_preview_v1:';
  static const _maxEntries = 40;
  static const _maxAge = Duration(hours: 24);
  static Future<void> _tail = Future<void>.value();

  static Future<Map<String, dynamic>?> read(String key) async {
    try {
      await _tail;
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefix$key');
      if (raw == null) return null;
      final stored = jsonDecode(raw) as Map;
      final date = DateTime.tryParse(stored['at'] as String? ?? '');
      if (date == null || DateTime.now().difference(date) > _maxAge) {
        return null;
      }
      return Map<String, dynamic>.from(stored['data'] as Map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String key, Map<String, dynamic> data) {
    final op = _tail.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final encoded = jsonEncode({
          'at': DateTime.now().toIso8601String(),
          'data': data,
        });
        if (encoded.length > 512 * 1024) return;
        await prefs.setString('$_prefix$key', encoded);
        final counts = key.startsWith('counts:');
        final keys = prefs
            .getKeys()
            .where(
              (k) =>
                  k.startsWith(_prefix) &&
                  k.startsWith('${_prefix}counts:') == counts,
            )
            .toList();
        String date(String k) {
          try {
            return (jsonDecode(prefs.getString(k)!) as Map)['at'] as String;
          } catch (_) {
            return '';
          }
        }

        keys.sort((a, b) => date(b).compareTo(date(a)));
        for (final old in keys.skip(_maxEntries)) {
          await prefs.remove(old);
        }
      } catch (_) {
        // A temporary or unavailable cache must not break a successful request.
      }
    });
    _tail = op.catchError((Object _) {});
    return op;
  }
}
