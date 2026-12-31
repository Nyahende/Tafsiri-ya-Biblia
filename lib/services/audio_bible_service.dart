import 'dart:async';
import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as just_audio;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/audio_content_type.dart';
import '../models/tenzi.dart';
import 'audio_bible_catalog.dart';
import 'audio_bible_download_service.dart';
import 'tenzi_audio_catalog.dart';
import 'tenzi_audio_download_service.dart';
import 'tenzi_audio_media_item.dart';
import 'tenzi_audio_source_policy.dart';
import 'tenzi_service.dart';

late final AudioBibleHandler audioBibleHandler;

Future<void> initializeAudioBibleService() async {
  // Load the small local Audio Bible manifest before the app starts.
  // This keeps the books/chapter catalogue independent of the internet.
  await initializeAudioBibleCatalog();

  audioBibleHandler = await AudioService.init(
    builder: AudioBibleHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId:
          'com.nyahende.tafsiriyabiblia.audio_playback',
      androidNotificationChannelName: 'Biblia ya Sauti',
      androidNotificationChannelDescription:
          'Udhibiti wa usomaji wa Biblia kwa sauti',
      androidNotificationOngoing: false,
      androidShowNotificationBadge: false,
      fastForwardInterval: Duration(seconds: 10),
      rewindInterval: Duration(seconds: 10),
    ),
  );

  final AudioSession session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration.speech());
}

enum AudioBiblePlaybackMode { stopAfterChapter, autoNext, repeatChapter }

enum TenziPlaybackMode { stop, next, repeat }

/// Snapshot of the last locally saved listening position.
class AudioBibleSavedProgress {
  const AudioBibleSavedProgress({
    required this.chapter,
    required this.position,
    required this.duration,
  });

  final AudioBibleChapter chapter;
  final Duration position;
  final Duration duration;
}

/// A chapter previously opened in the audio player.
class AudioBibleHistoryEntry {
  const AudioBibleHistoryEntry({
    required this.chapter,
    required this.position,
    required this.duration,
  });

  final AudioBibleChapter chapter;
  final Duration position;
  final Duration duration;
}

class AudioBibleHandler extends BaseAudioHandler with SeekHandler {
  AudioBibleHandler() {
    playbackMode.addListener(_onPlaybackModeChanged);
    _restoreSavedSpeed();

    _player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object error, StackTrace stackTrace) {
        playbackState.add(
          playbackState.value.copyWith(
            processingState: AudioProcessingState.error,
            errorMessage: error.toString(),
          ),
        );
      },
    );

    _player.durationStream.listen((Duration? duration) {
      final MediaItem? currentItem = mediaItem.value;

      if (currentItem == null || duration == null) {
        return;
      }

      if (currentItem.duration != duration) {
        mediaItem.add(currentItem.copyWith(duration: duration));
      }
    });

    _player.playerStateStream.listen((just_audio.PlayerState state) {
      if (state.processingState == just_audio.ProcessingState.completed) {
        _handleChapterCompleted();
      }
    });

    // Periodically remember the listening position.
    _player.positionStream.listen((Duration position) {
      if (!_player.playing || _restoringPosition || _sourceLoading) {
        return;
      }

      final AudioBibleChapter? chapter = currentChapter;
      if (chapter == null) {
        return;
      }

      final int seconds = position.inSeconds;

      if (seconds >= _lastSavedSecond + 5 || seconds < _lastSavedSecond) {
        _lastSavedSecond = seconds;
        _savePlaybackPosition();
      }
    });
  }

  final just_audio.AudioPlayer _player = just_audio.AudioPlayer();

  /// Default audiobook behaviour: continue to the next chapter.
  final ValueNotifier<AudioBiblePlaybackMode> playbackMode =
      ValueNotifier<AudioBiblePlaybackMode>(AudioBiblePlaybackMode.autoNext);

  static const String _speedKey = 'audio_bible_playback_speed_v1';
  static const List<double> supportedSpeeds = <double>[
    0.75,
    1.0,
    1.25,
    1.5,
    2.0,
  ];
  final ValueNotifier<double> playbackSpeed = ValueNotifier<double>(1.0);
  Future<void>? _speedRestore;

  Future<void> _restoreSavedSpeed() {
    return _speedRestore ??= _readSavedSpeed();
  }

  Future<void> _readSavedSpeed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getDouble(_speedKey) ?? 1.0;
      final speed = supportedSpeeds.contains(stored) ? stored : 1.0;
      await _player.setSpeed(speed);
      playbackSpeed.value = speed;
      _broadcastState(_player.playbackEvent);
    } catch (error) {
      debugPrint('Audio Bible speed restore failed: $error');
    }
  }

  bool _handlingCompletion = false;
  bool _sourceLoading = false;
  bool _stopRequested = false;
  String? _hymnLocalPath;
  double _hymnSpeed = 1.0;
  final hymnMode = ValueNotifier<TenziPlaybackMode>(TenziPlaybackMode.stop);
  Future<void>? _hymnPreferences;
  static const _hymnSpeedKey = 'tenzi_speed_v1';
  static const _hymnModeKey = 'tenzi_mode_v1';
  static const _hymnHistoryKey = 'tenzi_history_v1';
  Future<void> _hymnSave = Future<void>.value();

  Future<void> initializeHymnPreferences() =>
      _hymnPreferences ??= _readHymnPreferences();

  Future<void> _readHymnPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final speed = prefs.getDouble(_hymnSpeedKey) ?? 1.0;
    if (supportedSpeeds.contains(speed)) _hymnSpeed = speed;
    final mode = prefs.getString(_hymnModeKey);
    hymnMode.value = TenziPlaybackMode.values.firstWhere(
      (value) => value.name == mode,
      orElse: () => TenziPlaybackMode.stop,
    );
  }

  Future<void> setHymnMode(TenziPlaybackMode mode) async {
    await initializeHymnPreferences();
    hymnMode.value = mode;
    _onPlaybackModeChanged();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_hymnModeKey, mode.name);
  }

  Future<List<int>> getHymnHistory() async {
    await _hymnSave;
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_hymnHistoryKey) ?? <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .toList();
  }

  Future<void> _recordHymn(int number) {
    _hymnSave = _hymnSave
        .then((_) async {
          final prefs = await SharedPreferences.getInstance();
          final records = prefs.getStringList(_hymnHistoryKey) ?? <String>[];
          records.remove('$number');
          records.insert(0, '$number');
          await prefs.setStringList(_hymnHistoryKey, records.take(20).toList());
        })
        .catchError((Object error) {
          debugPrint('Tenzi history save failed: $error');
        });
    return _hymnSave;
  }

  int? adjacentHymnNumber(int number, {required bool forward}) {
    final catalog = TenziAudioCatalog.instance;
    if (!catalog.isLoaded) return null;
    for (
      var n = number + (forward ? 1 : -1);
      n >= 1 && n <= catalog.expectedHymns;
      n += forward ? 1 : -1
    ) {
      if (catalog.hasAudio(n)) return n;
    }
    return null;
  }

  Future<void> _skipHymn({required bool forward}) async {
    final current = currentHymn;
    if (current == null || _sourceLoading) return;
    final number = adjacentHymnNumber(current.number, forward: forward);
    if (number == null) return;
    final hymn = await TenziService.getTenziByNumber(number);
    if (hymn == null ||
        currentHymn?.number != current.number ||
        _sourceLoading) {
      return;
    }
    final track = TenziAudioCatalog.instance.findTrack(number);
    if (track == null) return;
    final canPlay = await _withSourceLoad(
      () => _prepareHymn(track, createTenziMediaItem(hymn: hymn, track: track)),
    );
    if (canPlay && currentHymn?.number == number) {
      unawaited(
        play().catchError((Object error) {
          debugPrint('Tenzi skip failed: $error');
        }),
      );
    }
  }

  // STEP 1A: Local playback persistence.
  static const String _savedBookKey = 'audio_bible_last_book_id';
  static const String _savedChapterKey = 'audio_bible_last_chapter_number';
  static const String _savedPositionKey = 'audio_bible_last_position_ms';
  static const String _savedDurationKey = 'audio_bible_last_duration_ms';
  static const String _historyKey = 'audio_bible_listening_history_v1';
  static const int _historyLimit = 10;

  // Prevent active playback from immediately recreating deleted history.
  final Set<String> _historyExcludedUntilReload = <String>{};

  String _historyId(String bookId, int chapterNumber) =>
      '$bookId::$chapterNumber';

  /// Remove only this chapter's history entry; leave playback and
  /// Step 1A's last-listened position untouched.
  Future<void> removeListeningHistoryEntry(AudioBibleChapter chapter) {
    final id = _historyId(chapter.bookId, chapter.chapterNumber);
    _historyExcludedUntilReload.add(id);
    _pendingSave = _pendingSave
        .catchError((Object error) {
          debugPrint('Audio Bible previous save error: $error');
        })
        .then((_) async {
          final prefs = await SharedPreferences.getInstance();
          final records = _readHistoryRecords(prefs);
          records.removeWhere(
            (record) =>
                record['bookId'] == chapter.bookId &&
                record['chapterNumber'] == chapter.chapterNumber,
          );
          final saved = await prefs.setString(_historyKey, jsonEncode(records));
          if (!saved) throw StateError('Could not save listening history');
        });
    return _pendingSave;
  }

  /// Clear history only, without stopping audio or resetting Continue Listening.
  Future<void> clearListeningHistory() {
    final chapter = currentChapter;
    if (chapter != null) {
      _historyExcludedUntilReload.add(
        _historyId(chapter.bookId, chapter.chapterNumber),
      );
    }
    _pendingSave = _pendingSave
        .catchError((Object error) {
          debugPrint('Audio Bible previous save error: $error');
        })
        .then((_) async {
          final prefs = await SharedPreferences.getInstance();
          final saved = await prefs.remove(_historyKey);
          if (!saved) throw StateError('Could not clear listening history');
        });
    return _pendingSave;
  }

  int _lastSavedSecond = -5;
  bool _restoringPosition = false;

  // Serialize preference writes so an older position cannot
  // overwrite a newer one when writes overlap.
  Future<void> _pendingSave = Future<void>.value();

  /// Read Step 1A's existing preferences without changing playback.
  Future<AudioBibleSavedProgress?> getSavedProgress() async {
    await _pendingSave;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? bookId = prefs.getString(_savedBookKey);
      final int? number = prefs.getInt(_savedChapterKey);
      if (bookId == null || number == null) return null;

      final AudioBibleChapter? chapter = findAudioBibleChapter(
        bookId: bookId,
        chapterNumber: number,
      );
      if (chapter == null) return null;

      final int positionMs = prefs.getInt(_savedPositionKey) ?? 0;
      final int durationMs = prefs.getInt(_savedDurationKey) ?? 0;
      if (positionMs <= 0) return null;
      if (durationMs > 0 && durationMs - positionMs <= 3000) {
        return null;
      }

      return AudioBibleSavedProgress(
        chapter: chapter,
        position: Duration(milliseconds: positionMs),
        duration: Duration(milliseconds: durationMs > 0 ? durationMs : 0),
      );
    } catch (error) {
      debugPrint('Audio Bible saved progress read failed: $error');
      return null;
    }
  }

  /// Newest first; invalid or unavailable chapters are ignored.
  Future<List<AudioBibleHistoryEntry>> getListeningHistory() async {
    await _pendingSave;
    try {
      final prefs = await SharedPreferences.getInstance();
      final records = _readHistoryRecords(prefs);
      final entries = <AudioBibleHistoryEntry>[];
      for (final record in records) {
        final bookId = record['bookId'];
        final number = record['chapterNumber'];
        if (bookId is! String || number is! int) continue;
        final chapter = findAudioBibleChapter(
          bookId: bookId,
          chapterNumber: number,
        );
        if (chapter == null) continue;
        final position = record['positionMs'];
        final duration = record['durationMs'];
        entries.add(
          AudioBibleHistoryEntry(
            chapter: chapter,
            position: Duration(
              milliseconds: position is int && position > 0 ? position : 0,
            ),
            duration: Duration(
              milliseconds: duration is int && duration > 0 ? duration : 0,
            ),
          ),
        );
      }
      return entries;
    } catch (error) {
      debugPrint('Audio Bible history read failed: $error');
      return <AudioBibleHistoryEntry>[];
    }
  }

  List<Map<String, dynamic>> _readHistoryRecords(SharedPreferences prefs) {
    final raw = prefs.getString(_historyKey);
    if (raw == null) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Map<String, dynamic>>[];
      return decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .take(_historyLimit)
          .toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  /// Identifies the content currently associated with the shared player.
  AudioContentType get currentContentType =>
      AudioContentType.fromMediaId(mediaItem.value?.id);

  /// Indicates whether the current content is a Bible chapter.
  bool get isBibleContent =>
      currentContentType == AudioContentType.bibleChapter;

  /// Indicates whether the current content is a hymn.
  bool get isHymnContent => currentContentType == AudioContentType.hymn;

  /// Returns the current Bible chapter only when Bible content is loaded.
  AudioBibleChapter? get currentChapter {
    if (!isBibleContent) {
      return null;
    }

    final currentItem = mediaItem.value;
    if (currentItem == null) {
      return null;
    }

    return findAudioBibleChapterByMediaId(currentItem.id);
  }

  /// Returns the current hymn recording only when hymn content is selected.
  TenziAudioTrack? get currentHymn {
    if (!isHymnContent) {
      return null;
    }

    final catalog = TenziAudioCatalog.instance;
    if (!catalog.isLoaded) {
      return null;
    }

    final currentItem = mediaItem.value;
    if (currentItem == null) {
      return null;
    }

    return catalog.findByMediaId(currentItem.id);
  }

  /// Determines whether a specific hymn recording is selected.
  bool isHymnLoaded(TenziAudioTrack track) {
    return !_sourceLoading &&
        isHymnContent &&
        mediaItem.value?.id == track.mediaId;
  }

  /// A previously streamed hymn must be reloaded when an offline recording
  /// becomes available, or when a downloaded source needs recovery.
  bool needsDownloadedHymnSource(TenziAudioTrack track) {
    return !_sourceLoading &&
        TenziAudioSourcePolicy.needsDownloadReload(
          sameHymn: mediaItem.value?.id == track.mediaId,
          downloaded: TenziAudioDownloadService.instance.isDownloaded(track),
          usingLocalFile: _hymnLocalPath != null,
          sourceReady:
              _player.processingState != just_audio.ProcessingState.idle &&
              playbackState.value.processingState != AudioProcessingState.error,
        );
  }

  bool get hasPreviousChapter {
    final AudioBibleChapter? chapter = currentChapter;

    return chapter != null && previousAudioBibleChapter(chapter) != null;
  }

  bool get hasNextChapter {
    final AudioBibleChapter? chapter = currentChapter;

    return chapter != null && nextAudioBibleChapter(chapter) != null;
  }

  Future<void> _savePlaybackPosition({
    Duration? position,
    AudioBibleChapter? chapter,
  }) {
    final AudioBibleChapter? targetChapter = chapter ?? currentChapter;

    if (targetChapter == null) {
      return _pendingSave;
    }

    final int positionMs = (position ?? _player.position).inMilliseconds;

    final int durationMs = _player.duration?.inMilliseconds ?? 0;

    final String bookId = targetChapter.bookId;
    final int chapterNumber = targetChapter.chapterNumber;

    _pendingSave = _pendingSave
        .catchError((Object error) {
          debugPrint('Audio Bible previous save error: $error');
        })
        .then((_) async {
          try {
            final SharedPreferences prefs =
                await SharedPreferences.getInstance();

            await prefs.setString(_savedBookKey, bookId);
            await prefs.setInt(_savedChapterKey, chapterNumber);
            await prefs.setInt(_savedPositionKey, positionMs);
            await prefs.setInt(_savedDurationKey, durationMs);
            // Keep Step 1A intact even when history has been deleted.
            if (_historyExcludedUntilReload.contains(
              _historyId(bookId, chapterNumber),
            )) {
              return;
            }
            // Update history in the same serialized write as Step 1A.
            final history = _readHistoryRecords(prefs);
            history.removeWhere(
              (entry) =>
                  entry['bookId'] == bookId &&
                  entry['chapterNumber'] == chapterNumber,
            );
            history.insert(0, <String, dynamic>{
              'bookId': bookId,
              'chapterNumber': chapterNumber,
              'positionMs': positionMs < 0 ? 0 : positionMs,
              'durationMs': durationMs,
            });
            await prefs.setString(
              _historyKey,
              jsonEncode(history.take(_historyLimit).toList()),
            );
          } catch (error) {
            debugPrint('Audio Bible position save failed: $error');
          }
        });

    return _pendingSave;
  }

  Future<void> _restorePlaybackPosition(AudioBibleChapter chapter) async {
    _restoringPosition = true;

    try {
      // Wait for pending saves before reading stored progress.
      await _pendingSave;

      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final String? savedBookId = prefs.getString(_savedBookKey);

      final int? savedChapterNumber = prefs.getInt(_savedChapterKey);

      int savedPositionMs;
      if (savedBookId == chapter.bookId &&
          savedChapterNumber == chapter.chapterNumber) {
        savedPositionMs = prefs.getInt(_savedPositionKey) ?? 0;
      } else {
        final matches = _readHistoryRecords(prefs).where(
          (entry) =>
              entry['bookId'] == chapter.bookId &&
              entry['chapterNumber'] == chapter.chapterNumber,
        );
        if (matches.isEmpty) return;
        final stored = matches.first['positionMs'];
        savedPositionMs = stored is int ? stored : 0;
      }

      if (savedPositionMs <= 0) {
        return;
      }

      final Duration? duration = _player.duration;

      if (duration != null) {
        final int remainingMs = duration.inMilliseconds - savedPositionMs;

        // A finished or nearly finished chapter starts
        // from the beginning instead of its final seconds.
        if (remainingMs <= 3000) {
          await _player.seek(Duration.zero);
          _lastSavedSecond = -5;
          return;
        }
      }

      await _player.seek(Duration(milliseconds: savedPositionMs));

      _lastSavedSecond = savedPositionMs ~/ 1000;
    } catch (error) {
      debugPrint('Audio Bible position restore failed: $error');
    } finally {
      _restoringPosition = false;
    }
  }

  Future<void> loadChapter(
    AudioBibleChapter chapter, {
    bool autoplay = true,
  }) async {
    final canPlay = await _withSourceLoad(() => _prepareChapter(chapter));
    if (canPlay && autoplay && isChapterLoaded(chapter)) {
      await play();
    }
  }

  Future<bool> _withSourceLoad(Future<void> Function() prepare) async {
    if (_sourceLoading) {
      throw StateError('Audio source is currently loading.');
    }
    _sourceLoading = true;
    try {
      await prepare();
      return !_stopRequested;
    } finally {
      try {
        if (_stopRequested) {
          await _stopPlayback();
        }
      } finally {
        _stopRequested = false;
        _sourceLoading = false;
        if (mediaItem.value != null) {
          _broadcastState(_player.playbackEvent);
        }
      }
    }
  }

  Future<void> _clearFailedSource() async {
    _hymnLocalPath = null;
    mediaItem.add(null);
    queue.add(const <MediaItem>[]);
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('Audio source cleanup failed: $error');
    }
  }

  Future<void> _prepareChapter(AudioBibleChapter chapter) async {
    await _restoreSavedSpeed();
    // Explicitly opening a chapter allows it back into listening history.
    _historyExcludedUntilReload.remove(
      _historyId(chapter.bookId, chapter.chapterNumber),
    );
    final MediaItem requestedItem = _mediaItemForChapter(chapter);

    final MediaItem? currentItem = mediaItem.value;

    final bool isSameChapter = currentItem?.id == requestedItem.id;

    if (!isSameChapter) {
      _hymnLocalPath = null;
      // Preserve the old chapter's position before switching.
      if (currentChapter != null) {
        final completed =
            _player.processingState == just_audio.ProcessingState.completed;
        await _player.pause();
        await _savePlaybackPosition(position: completed ? Duration.zero : null);
      }

      await _player.stop();
      try {
        await _player.setSpeed(playbackSpeed.value);
      } catch (_) {
        await _clearFailedSource();
        rethrow;
      }

      final AudioBibleBook? book = findAudioBibleBookById(chapter.bookId);

      if (book != null) {
        queue.add(
          availableAudioChaptersForBook(
            book,
          ).map(_mediaItemForChapter).toList(growable: false),
        );
      }

      mediaItem.add(requestedItem);

      _lastSavedSecond = -5;
      _restoringPosition = true;

      try {
        // Step 2B: Prefer a completed download, including when auto-advancing
        // or skipping chapters. Otherwise retain the original R2 streaming path.
        final localFile = await AudioBibleDownloadService.instance.localFile(
          chapter,
        );
        Duration? duration;
        if (localFile != null) {
          try {
            duration = await _player.setFilePath(localFile.path);
            debugPrint('Audio Bible: playing downloaded ${chapter.mediaId}');
          } catch (error) {
            // A file may become unreadable or be removed by the OS. When
            // online, fall back to the existing stream rather than failing.
            debugPrint('Audio Bible local file failed; trying R2: $error');
            duration = await _player.setUrl(chapter.audioUrl);
          }
        } else {
          duration = await _player.setUrl(chapter.audioUrl);
        }

        mediaItem.add(requestedItem.copyWith(duration: duration));

        playbackState.add(
          playbackState.value.copyWith(
            processingState: AudioProcessingState.ready,
            playing: false,
            updatePosition: Duration.zero,
            bufferedPosition: Duration.zero,
            speed: _player.speed,
          ),
        );
      } catch (_) {
        await _clearFailedSource();
        rethrow;
      } finally {
        _restoringPosition = false;
      }

      // Restore a previously listened chapter (including history entries).
      await _restorePlaybackPosition(chapter);
      await _savePlaybackPosition();
    } else if (_player.processingState ==
        just_audio.ProcessingState.completed) {
      await _player.seek(Duration.zero);
      _lastSavedSecond = -5;
    }
  }

  /// Loads a catalogue-backed hymn, preferring a verified local download.
  /// Returns false for an unavailable recording without interrupting audio.
  Future<bool> loadHymn(Tenzi hymn, {bool autoplay = true}) async {
    final catalog = TenziAudioCatalog.instance;
    await catalog.load();
    final track = catalog.findTrack(hymn.number);
    if (track == null) return false;
    final requestedItem = createTenziMediaItem(hymn: hymn, track: track);

    final canPlay = await _withSourceLoad(
      () => _prepareHymn(track, requestedItem),
    );
    if (canPlay && autoplay && isHymnLoaded(track)) {
      await play();
    }
    return true;
  }

  Future<void> _prepareHymn(
    TenziAudioTrack track,
    MediaItem requestedItem,
  ) async {
    await initializeHymnPreferences();
    await _restoreSavedSpeed();
    // Check the actual verified file even when the media ID did not change.
    final localFile = await TenziAudioDownloadService.instance.localFile(track);
    final sameHymn = mediaItem.value?.id == track.mediaId;
    final sourceReady =
        _player.processingState != just_audio.ProcessingState.idle &&
        playbackState.value.processingState != AudioProcessingState.error;
    if (TenziAudioSourcePolicy.canReuse(
      sameHymn: sameHymn,
      loadedLocalPath: _hymnLocalPath,
      availableLocalPath: localFile?.path,
      sourceReady: sourceReady,
    )) {
      if (_player.processingState == just_audio.ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      return;
    }
    final resumePosition =
        sameHymn &&
            _player.processingState != just_audio.ProcessingState.completed
        ? _player.position
        : Duration.zero;
    _hymnLocalPath = null;
    if (currentChapter != null) {
      await _player.pause();
      await _savePlaybackPosition();
    }
    await _player.stop();
    try {
      queue.add(<MediaItem>[requestedItem]);
      mediaItem.add(requestedItem);
      await _player.setSpeed(_hymnSpeed);
      Duration? duration;
      if (localFile != null) {
        // A verified download is the selected source. Do not silently require
        // internet if the local player fails: surface the error for recovery.
        duration = await _player.setFilePath(localFile.path);
        _hymnLocalPath = localFile.path;
        debugPrint('[TENZI] hymn=${track.number} source=offline');
      } else {
        duration = await _player.setUrl(track.audioUrl);
        debugPrint('[TENZI] hymn=${track.number} source=online');
      }
      if (resumePosition > Duration.zero &&
          (duration == null || resumePosition < duration)) {
        await _player.seek(resumePosition);
      }
      mediaItem.add(
        requestedItem.copyWith(duration: duration ?? track.duration),
      );
    } catch (_) {
      await _clearFailedSource();
      rethrow;
    }
  }

  bool isChapterLoaded(AudioBibleChapter chapter) {
    return mediaItem.value?.id == chapter.mediaId;
  }

  void setPlaybackMode(AudioBiblePlaybackMode mode) {
    if (playbackMode.value == mode) {
      return;
    }

    playbackMode.value = mode;
  }

  @override
  Future<void> play() async {
    if (_sourceLoading || mediaItem.value == null) return;
    final hymn = currentHymn;
    if (hymn != null) {
      // Also applies to system/notification controls and resumed playback.
      if (needsDownloadedHymnSource(hymn)) {
        final requested = mediaItem.value!;
        final canPlay = await _withSourceLoad(
          () => _prepareHymn(hymn, requested),
        );
        if (!canPlay || !isHymnLoaded(hymn)) return;
      }
      unawaited(_recordHymn(hymn.number));
    }
    await _player.play();
  }

  @override
  Future<void> pause() async {
    if (_sourceLoading) return;
    final id = mediaItem.value?.id;
    await _player.pause();
    if (!_sourceLoading && mediaItem.value?.id == id) {
      await _savePlaybackPosition();
    }
  }

  @override
  Future<void> seek(Duration position) async {
    if (_sourceLoading || mediaItem.value == null) return;
    final id = mediaItem.value?.id;
    await _player.seek(position);
    if (!_sourceLoading && mediaItem.value?.id == id) {
      _lastSavedSecond = position.inSeconds;
      await _savePlaybackPosition();
    }
  }

  @override
  Future<void> setSpeed(double speed) async {
    if (!supportedSpeeds.contains(speed)) {
      throw ArgumentError.value(speed, 'speed', 'Unsupported playback speed');
    }
    if (_sourceLoading) return;
    await _restoreSavedSpeed();
    if (_sourceLoading) return;
    final hymnSpeedChange = isHymnContent;
    await _player.setSpeed(speed);
    if (hymnSpeedChange) {
      _hymnSpeed = speed;
      _broadcastState(_player.playbackEvent);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_hymnSpeedKey, speed);
      return;
    }
    playbackSpeed.value = speed;
    _broadcastState(_player.playbackEvent);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_speedKey, speed);
    } catch (error) {
      debugPrint('Audio Bible speed save failed: $error');
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (isHymnContent) {
      await _skipHymn(forward: false);
      return;
    }
    final AudioBibleChapter? chapter = currentChapter;

    if (chapter == null) {
      return;
    }

    final AudioBibleChapter? previous = previousAudioBibleChapter(chapter);

    if (previous == null) {
      return;
    }

    await loadChapter(previous);
  }

  @override
  Future<void> skipToNext() async {
    if (isHymnContent) {
      await _skipHymn(forward: true);
      return;
    }
    final AudioBibleChapter? chapter = currentChapter;

    if (chapter == null) {
      return;
    }

    final AudioBibleChapter? next = nextAudioBibleChapter(chapter);

    if (next == null) {
      return;
    }

    await loadChapter(next);
  }

  @override
  Future<void> stop() async {
    if (_sourceLoading) {
      _stopRequested = true;
      return;
    }
    await _withSourceLoad(_stopPlayback);
  }

  Future<void> _stopPlayback() async {
    // Save before stopping, because stopping may reset
    // the player's current position.
    await _savePlaybackPosition();

    await _player.stop();

    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.idle,
        playing: false,
        updatePosition: _player.position,
      ),
    );

    await super.stop();
  }

  Future<void> togglePlayPause() async {
    if (_sourceLoading || mediaItem.value == null) return;
    if (_player.processingState == just_audio.ProcessingState.completed) {
      await _player.seek(Duration.zero);
      _lastSavedSecond = -5;
      await play();
      return;
    }

    if (_player.playing) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> _handleChapterCompleted() async {
    if (_handlingCompletion || _sourceLoading) return;
    if (_player.processingState != just_audio.ProcessingState.completed) {
      return;
    }
    _handlingCompletion = true;
    var resume = false;
    try {
      final canPlay = await _withSourceLoad(() async {
        final chapter = currentChapter;
        if (chapter == null) {
          final current = currentHymn;
          await _player.pause();
          if (current == null) return;
          if (hymnMode.value == TenziPlaybackMode.repeat) {
            await _player.seek(Duration.zero);
            resume = true;
          } else if (hymnMode.value == TenziPlaybackMode.next) {
            final number = adjacentHymnNumber(current.number, forward: true);
            if (number != null) {
              final hymn = await TenziService.getTenziByNumber(number);
              final track = TenziAudioCatalog.instance.findTrack(number);
              if (hymn != null && track != null) {
                await _prepareHymn(
                  track,
                  createTenziMediaItem(hymn: hymn, track: track),
                );
                resume = true;
              }
            }
          }
          return;
        }
        await _savePlaybackPosition(chapter: chapter, position: Duration.zero);
        switch (playbackMode.value) {
          case AudioBiblePlaybackMode.repeatChapter:
            await _player.seek(Duration.zero);
            _lastSavedSecond = -5;
            resume = true;
            break;
          case AudioBiblePlaybackMode.autoNext:
            final next = nextAudioBibleChapter(chapter);
            if (next != null) {
              await _prepareChapter(next);
              resume = true;
            } else {
              await _player.pause();
            }
            break;
          case AudioBiblePlaybackMode.stopAfterChapter:
            await _player.pause();
            break;
        }
      });
      resume = resume && canPlay;
    } catch (error) {
      resume = false;
      debugPrint('Audio completion failed: $error');
    } finally {
      _handlingCompletion = false;
    }
    // Do not hold the completion guard for the duration of playback.
    if (resume) {
      unawaited(
        play().catchError((Object error) {
          debugPrint('Audio continuation failed: $error');
        }),
      );
    }
  }

  MediaItem _mediaItemForChapter(AudioBibleChapter chapter) {
    return MediaItem(
      id: chapter.mediaId,
      album: 'Biblia ya Sauti',
      title: chapter.title,
      artist: 'Jifunze Biblia',
      extras: <String, dynamic>{
        'bookId': chapter.bookId,
        'bookName': chapter.bookName,
        'chapterNumber': chapter.chapterNumber,
        'audioUrl': chapter.audioUrl,
        'remotePath': chapter.remotePath,
      },
    );
  }

  void _onPlaybackModeChanged() {
    playbackState.add(
      playbackState.value.copyWith(
        repeatMode:
            (isHymnContent
                ? hymnMode.value == TenziPlaybackMode.repeat
                : playbackMode.value == AudioBiblePlaybackMode.repeatChapter)
            ? AudioServiceRepeatMode.one
            : AudioServiceRepeatMode.none,
      ),
    );
  }

  void _broadcastState(just_audio.PlaybackEvent event) {
    final bool playing = _player.playing;

    playbackState.add(
      PlaybackState(
        controls: <MediaControl>[
          MediaControl.skipToPrevious,
          MediaControl.rewind,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.fastForward,
          MediaControl.skipToNext,
        ],
        systemActions: const <MediaAction>{
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.setSpeed,
        },
        androidCompactActionIndices: const <int>[1, 2, 3],
        processingState: _transformProcessingState(_player.processingState),
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        repeatMode:
            (isHymnContent
                ? hymnMode.value == TenziPlaybackMode.repeat
                : playbackMode.value == AudioBiblePlaybackMode.repeatChapter)
            ? AudioServiceRepeatMode.one
            : AudioServiceRepeatMode.none,
      ),
    );
  }

  AudioProcessingState _transformProcessingState(
    just_audio.ProcessingState state,
  ) {
    switch (state) {
      case just_audio.ProcessingState.idle:
        return AudioProcessingState.idle;
      case just_audio.ProcessingState.loading:
        return AudioProcessingState.loading;
      case just_audio.ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case just_audio.ProcessingState.ready:
        return AudioProcessingState.ready;
      case just_audio.ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }
}
