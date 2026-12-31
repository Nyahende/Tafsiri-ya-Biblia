import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'daily_verse_notification_service.dart';

/// Firebase broadcasts contain only a public sermon ID, never private data.
class MahubiriPushService {
  MahubiriPushService._();

  static const topic = 'mahubiri_new_sermons_v1';
  static const _preference = 'mahubiri_push_enabled_v1';
  static final ValueNotifier<bool?> enabled = ValueNotifier<bool?>(null);
  static void Function(String sermonId)? onOpen;
  static bool _ready = false;
  static bool _initialized = false;
  static bool _changing = false;
  static String? _pending;
  static final Set<String> _seen = {};

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  // Enable only after registering the production iOS bundle ID and APNs.
  static bool get _ios =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS &&
      const bool.fromEnvironment('MAHUBIRI_IOS_PUSH');
  static bool get supported => _android || _ios;

  static String? sermonIdFromData(Map<String, dynamic> data) {
    if (data['type'] != 'mahubiri_sermon') return null;
    final id = data['sermon_id'];
    if (id is! String ||
        !RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(id)) {
      return null;
    }
    return id.toLowerCase();
  }

  static void openSermon(String id) {
    final validated = sermonIdFromData({
      'type': 'mahubiri_sermon',
      'sermon_id': id,
    });
    if (validated == null) return;
    _pending = validated;
    _openPending();
  }

  static void homeReady() {
    _ready = true;
    _openPending();
  }

  static void _openPending() {
    final id = _pending;
    final handler = onOpen;
    if (!_ready || id == null || handler == null) return;
    _pending = null;
    handler(id);
  }

  static void _handle(RemoteMessage message) {
    final id = sermonIdFromData(message.data);
    if (id == null) return;
    final key = message.messageId;
    if (key != null && !_remember(key)) return;
    openSermon(id);
  }

  static bool _remember(String id) {
    if (_seen.contains(id)) return false;
    if (_seen.length >= 100) _seen.remove(_seen.first);
    _seen.add(id);
    return true;
  }

  static Future<void> initialize() async {
    if (!supported || _initialized) return;
    try {
      // Android native google-services.json is variant-specific, so the debug
      // package and release package each obtain the correct Firebase app ID.
      await Firebase.initializeApp();
      if (_android) {
        await DailyVerseNotificationService.createMahubiriChannel();
      }
      FirebaseMessaging.onMessageOpenedApp.listen(_handle);
      FirebaseMessaging.onMessage.listen((message) async {
        final id = sermonIdFromData(message.data);
        if (id == null || !_android || enabled.value != true) return;
        final notification = message.notification;
        if (notification == null) return;
        final key = message.messageId;
        if (key != null && !_remember('foreground:$key')) return;
        try {
          await DailyVerseNotificationService.showMahubiriNotification(
            sermonId: id,
            title: notification.title ?? 'Mahubiri mapya yamechapishwa!',
            body: notification.body ?? 'Gusa kutazama mahubiri.',
          );
        } catch (_) {
          debugPrint('[MAHUBIRI] Foreground notification unavailable.');
        }
      });
      _initialized = true;
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _handle(initial);
      if (_ios) {
        await FirebaseMessaging.instance
            .setForegroundNotificationPresentationOptions(
              alert: true,
              badge: false,
              sound: true,
            );
      }
      final preferences = await SharedPreferences.getInstance();
      final preference = preferences.getBool(_preference) ?? true;
      await _apply(preference, prompt: _ios && preference);
      FirebaseMessaging.instance.onRegistered.listen((_) {
        unawaited(_refreshPreference());
      });
    } catch (_) {
      debugPrint('[MAHUBIRI] Firebase notifications not available yet.');
    }
  }

  static Future<void> _refreshPreference() async {
    if (_changing) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await _apply(prefs.getBool(_preference) ?? true);
    } catch (_) {
      debugPrint('[MAHUBIRI] Notification subscription retry needed.');
    }
  }

  static Future<void> _apply(bool value, {bool prompt = false}) async {
    final messaging = FirebaseMessaging.instance;
    if (value) {
      final settings = prompt
          ? await messaging.requestPermission(alert: true, sound: true)
          : await messaging.getNotificationSettings();
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        enabled.value = false;
        return;
      }
      if (_ios && await messaging.getAPNSToken() == null) {
        enabled.value = null;
        return;
      }
      await messaging.subscribeToTopic(topic);
    } else {
      await messaging.unsubscribeFromTopic(topic);
    }
    enabled.value = value;
  }

  /// Change only the Mahubiri topic; daily local notifications are untouched.
  static Future<void> setEnabled(bool value) async {
    if (!_initialized || _changing) return;
    _changing = true;
    try {
      await _apply(value, prompt: value);
      if (enabled.value != value) {
        throw StateError('Notification permission unavailable');
      }
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_preference, value);
    } finally {
      _changing = false;
    }
  }
}
