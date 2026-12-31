import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'screens/sermon_detail_screen.dart';
import 'services/mahubiri_api.dart';
import 'services/mahubiri_push_service.dart';
import 'screens/verse_reading_screen.dart';
import 'services/daily_verse_notification_service.dart';
import 'services/audio_bible_service.dart';
import 'services/je_wajua_discovery_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeAudioBibleService();

  DailyVerseNotificationService.onMahubiriTap = MahubiriPushService.openSermon;
  MahubiriPushService.onOpen = (sermonId) {
    navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SermonDetailScreen(sermonId: sermonId, api: MahubiriApi()),
      ),
    );
  };
  await DailyVerseNotificationService.initialize();

  DailyVerseNotificationService.onNotificationTap =
      (DailyVerseNotificationTarget target) {
        final NavigatorState? navigator = navigatorKey.currentState;

        if (navigator == null) {
          return;
        }

        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => VerseReadingScreen(
              bookName: target.bookName,
              chapterNumber: target.chapterNumber,
              chapterCount: target.chapterCount,
              initialVerseNumber: target.verseNumber,
            ),
          ),
        );
      };

  // Je, Wajua? - choose a cited passage in the existing Bible reader.
  DailyVerseNotificationService.onJeWajuaRead = (JeWajuaDiscovery discovery) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final NavigatorState? navigator = navigatorKey.currentState;
      if (navigator == null) {
        return;
      }
      void openReference(JeWajuaReference reference) {
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => VerseReadingScreen(
              bookName: reference.bookName,
              chapterNumber: reference.chapterNumber,
              chapterCount: reference.chapterCount,
              initialVerseNumber: reference.verseNumber,
            ),
          ),
        );
      }

      if (discovery.references.length == 1) {
        openReference(discovery.references.first);
        return;
      }

      showModalBottomSheet<void>(
        context: navigator.context,
        builder: (BuildContext context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const ListTile(
                title: Text('📖 Soma Andiko'),
                subtitle: Text('Chagua kifungu cha kusoma'),
              ),
              for (final JeWajuaReference reference in discovery.references)
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(reference.display),
                  onTap: () {
                    // Keep the reference chooser in the navigation stack.
                    // Back from the Bible reader returns to this list.
                    openReference(reference);
                  },
                ),
            ],
          ),
        ),
      );
    });
  };

  runApp(const TafsiriYaBibliaApp());
  unawaited(MahubiriPushService.initialize());

  // Refresh Neno la Leo first, then Je, Wajua? at noon.
  // Both features keep separate scheduled notification IDs.
  unawaited(_scheduleNotificationsWithDiagnostics());
}

// Schedule each notification series independently so one failure cannot
// silently prevent the other series from being attempted.
Future<void> _scheduleNotificationsWithDiagnostics() async {
  debugPrint('[NOTIFICATIONS] Starting Neno la Leo scheduling...');
  try {
    await DailyVerseNotificationService.scheduleDailyVerseNotifications(
      daysToSchedule: 30,
    );
    debugPrint('[NOTIFICATIONS] Neno la Leo scheduling completed.');
  } catch (error, stackTrace) {
    debugPrint('[NOTIFICATIONS] Neno la Leo scheduling FAILED: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  debugPrint('[NOTIFICATIONS] Starting Je, Wajua? scheduling...');
  try {
    await DailyVerseNotificationService.scheduleJeWajuaNotifications(
      daysToSchedule: 30,
    );
    debugPrint('[NOTIFICATIONS] Je, Wajua? scheduling completed.');
  } catch (error, stackTrace) {
    debugPrint('[NOTIFICATIONS] Je, Wajua? scheduling FAILED: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

class TafsiriYaBibliaApp extends StatelessWidget {
  const TafsiriYaBibliaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Jifunze Biblia',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFFAF9F6),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD4A017),
          brightness: Brightness.light,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
