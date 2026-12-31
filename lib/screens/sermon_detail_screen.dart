import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:video_player/video_player.dart';

import '../models/sermon.dart';
import '../services/audio_bible_service.dart';
import '../services/bible_service.dart';
import '../services/mahubiri_api.dart';
import '../services/mahubiri_account_service.dart';
import 'mahubiri_profile_screen.dart';
import '../services/mahubiri_watch_history.dart';
import '../services/mahubiri_playback_progress.dart';
import '../services/mahubiri_playback_warmup.dart';
import 'mahubiri_widgets.dart';
import 'mahubiri_sermon_header.dart';
import 'sermon_engagement_panel.dart';
import 'verse_reading_screen.dart';

class SermonDetailScreen extends StatefulWidget {
  const SermonDetailScreen({
    super.key,
    required this.sermonId,
    required this.api,
    this.initialSermon,
    this.resumeImmediately = false,
  });
  final Sermon? initialSermon;
  final bool resumeImmediately;
  final String sermonId;
  final MahubiriApi api;

  @override
  State<SermonDetailScreen> createState() => _SermonDetailScreenState();
}

class _PreparedSermon {
  const _PreparedSermon(this.controller, this.saved);
  final VideoPlayerController controller;
  final MahubiriPlaybackEntry? saved;
}

class _SermonDetailScreenState extends State<SermonDetailScreen>
    with WidgetsBindingObserver {
  Sermon? _sermon;
  VideoPlayerController? _controller;
  bool _loading = true;
  bool _opening = false;
  bool _fullScreen = false;
  bool _foreground = true;
  bool _openingScripture = false;
  String? _error;
  String? _videoError;
  int _attempt = 0;
  int _engagementRevision = 0;
  bool _expandedDescription = false;
  MahubiriPlaybackEntry? _resume;
  Duration? _lastSaved;
  bool _hasPlayed = false;
  bool _wasPlaying = false;
  bool _autoStartPending = false;
  Timer? _warmExpiry;
  Stopwatch? _tapTimer;
  Duration? _tapStartPosition;
  late final _warmup = MahubiriPlaybackWarmup<_PreparedSermon>(
    create: _initializeVideo,
    release: (resource) => resource.controller.dispose(),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.initialSermon?.id == widget.sermonId) {
      _sermon = widget.initialSermon;
      _loading = false;
    }
    _autoStartPending = widget.resumeImmediately;
    unawaited(_readProgress());
    _load();
    // Only the selected episode is prepared. List thumbnails never start a
    // stream. Keep the thumbnail and Play button visible until the user acts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_warmPlayback());
      }
    });
  }

  Future<void> _readProgress() async {
    try {
      final entry = await MahubiriPlaybackProgress.entry(widget.sermonId);
      if (mounted) setState(() => _resume = entry);
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() {
      _loading = _sermon == null;
      _error = null;
    });
    try {
      final sermon = await widget.api.detail(widget.sermonId);
      if (!mounted) return;
      setState(() {
        _sermon = sermon;
        _loading = false;
      });
      if (_autoStartPending) {
        _autoStartPending = false;
        unawaited(_startVideo());
      } else {
        unawaited(_warmPlayback());
      }
    } catch (e) {
      if (e is MahubiriException && e.status == 404) {
        unawaited(
          MahubiriPlaybackProgress.remove(
            widget.sermonId,
          ).catchError((Object _) {}),
        );
      }
      if (!mounted) return;
      if (e is MahubiriException && e.status == 404) {
        _attempt++;
        _cancelWarmup();
        final player = _controller;
        if (player != null) {
          player.removeListener(_trackProgress);
          unawaited(player.dispose());
        }
        _controller = null;
        _opening = false;
      }
      setState(() {
        _loading = false;
        _error = _sermon != null && !(e is MahubiriException && e.status == 404)
            ? null
            : e is MahubiriException
            ? e.message
            : 'Mahubiri hayakuweza kupakiwa.';
      });
    }
  }

  Future<MahubiriPlaybackEntry?> _savedPosition() async {
    try {
      return await MahubiriPlaybackProgress.entry(widget.sermonId);
    } catch (_) {
      return null;
    }
  }

  /// Signed playback is still fetched from the server, which performs its
  /// existing publication and Cloudflare checks. No signed URL is persisted.
  Future<_PreparedSermon> _initializeVideo(bool Function() isCurrent) async {
    final timer = Stopwatch()..start();
    final savedFuture = _savedPosition();
    VideoPlayerController? candidate;
    try {
      // Read the local checkpoint and request access concurrently.
      final url = await widget.api.playback(widget.sermonId);
      final accessMs = timer.elapsedMilliseconds;
      if (!isCurrent() || !mounted || !_foreground) {
        throw const MahubiriPreparationCancelled();
      }
      final player = VideoPlayerController.networkUrl(
        url,
        formatHint: VideoFormat.hls,
      );
      candidate = player;
      await player.initialize().timeout(const Duration(seconds: 35));
      final initializationMs = timer.elapsedMilliseconds - accessMs;
      if (!isCurrent() || !mounted || !_foreground) {
        throw const MahubiriPreparationCancelled();
      }
      final saved = await savedFuture;
      if (saved != null &&
          saved.position > Duration.zero &&
          saved.position < player.value.duration) {
        await player
            .seekTo(saved.position)
            .timeout(const Duration(seconds: 15));
      }
      if (!isCurrent() || !mounted || !_foreground) {
        throw const MahubiriPreparationCancelled();
      }
      if (kDebugMode) {
        debugPrint(
          '[MAFUNDISHO] access=${accessMs}ms, player=${initializationMs}ms, prepared=${timer.elapsedMilliseconds}ms',
        );
      }
      candidate = null; // The warmup now owns this player until taken.
      return _PreparedSermon(player, saved);
    } finally {
      if (candidate != null) {
        await candidate.dispose();
      }
    }
  }

  Future<void> _warmPlayback() async {
    if (!mounted ||
        !_foreground ||
        _openingScripture ||
        _opening ||
        _controller != null ||
        _sermon == null ||
        _error != null ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    try {
      final resource = await _warmup.prepare();
      if (mounted &&
          !_opening &&
          _controller == null &&
          identical(_warmup.ready, resource)) {
        _warmExpiry?.cancel();
        // Avoid keeping a decoder or stream open indefinitely when browsing.
        _warmExpiry = Timer(const Duration(seconds: 60), _cancelWarmup);
      }
    } catch (_) {
      // Preparing is best-effort; the normal Play button can retry.
    }
  }

  void _cancelWarmup() {
    _warmExpiry?.cancel();
    _warmExpiry = null;
    _tapTimer = null;
    _tapStartPosition = null;
    unawaited(_warmup.discard().catchError((Object _) {}));
  }

  Future<void> _startVideo() async {
    if (_opening || !_foreground || _sermon == null || _error != null) {
      return;
    }
    _autoStartPending = false;
    _warmExpiry?.cancel();
    _tapTimer = Stopwatch()..start();
    _tapStartPosition = null;
    final attempt = ++_attempt;
    final previous = _controller;
    _checkpoint(force: true);
    previous?.removeListener(_trackProgress);
    setState(() {
      _controller = null;
      _fullScreen = false;
      _opening = true;
      _videoError = null;
    });
    try {
      if (previous != null) {
        await previous.dispose();
      }
      if (_warmup.ready?.controller.value.hasError == true) {
        await _warmup.discard();
      }
      if (!mounted || attempt != _attempt || !_foreground) {
        return;
      }
      // Reuse any initialized player or the in-flight preparation. A fast
      // tap during preparation doesn't create a duplicate Stream request.
      final prepared = await _warmup.prepare();
      if (!mounted ||
          attempt != _attempt ||
          !_foreground ||
          !_warmup.take(prepared)) {
        return;
      }
      final player = prepared.controller;
      final saved = prepared.saved;
      _lastSaved = saved?.position;
      _hasPlayed = false;
      _wasPlaying = false;
      _tapStartPosition = player.value.position;
      setState(() {
        _controller = player;
        _opening = false;
        _resume = saved;
      });
      player.addListener(_trackProgress);
      // Only the explicit Play/Continue action can pause Bible/Tenzi audio.
      if (_foreground) {
        await _play(player);
      }
    } catch (e) {
      if (!mounted || attempt != _attempt) {
        return;
      }
      setState(() {
        _opening = false;
        _videoError = e is MahubiriException
            ? e.message
            : 'Video haikuweza kuchezwa. Jaribu tena.';
      });
      _tapTimer = null;
    }
  }

  Future<void> _play(VideoPlayerController player) async {
    try {
      if (audioBibleHandler.playbackState.value.playing) {
        await audioBibleHandler.pause();
      }
      if (mounted &&
          _foreground &&
          !_openingScripture &&
          identical(player, _controller)) {
        if (player.value.position >= player.value.duration) {
          await player.seekTo(Duration.zero);
        }
        if (mounted &&
            _foreground &&
            !_openingScripture &&
            identical(player, _controller)) {
          await player.play();
          final sermon = _sermon;
          if (mounted &&
              identical(player, _controller) &&
              player.value.isPlaying &&
              sermon != null) {
            unawaited(
              MahubiriWatchHistory.record(sermon.id, sermon.title).catchError((
                Object _,
              ) {
                // A local history write must never interrupt video playback.
              }),
            );
          }
        }
      }
    } catch (_) {
      if (mounted && identical(player, _controller)) {
        setState(() => _videoError = 'Video haikuweza kuchezwa. Jaribu tena.');
      }
    }
  }

  void _trackProgress() {
    final player = _controller;
    if (player == null) return;
    final value = player.value;
    if (value.isPlaying) {
      _hasPlayed = true;
      final start = _tapStartPosition;
      final timer = _tapTimer;
      if (timer != null &&
          start != null &&
          !value.isBuffering &&
          value.position > start) {
        if (kDebugMode) {
          debugPrint(
            '[MAFUNDISHO] tap_to_playback=${timer.elapsedMilliseconds}ms',
          );
        }
        _tapTimer = null;
        _tapStartPosition = null;
      }
    }
    final paused = _wasPlaying && !value.isPlaying;
    _wasPlaying = value.isPlaying;
    _checkpoint(force: paused);
  }

  void _checkpoint({bool force = false}) {
    final player = _controller;
    final sermon = _sermon;
    if (player == null || sermon == null || !_hasPlayed) return;
    final value = player.value;
    if (!value.isInitialized ||
        value.hasError ||
        value.duration <= Duration.zero) {
      return;
    }
    final position = value.position;
    final completed = position >= value.duration;
    final last = _lastSaved;
    if (last == position && !completed) return;
    if (!force &&
        !completed &&
        last != null &&
        (position - last).inMilliseconds.abs() < 5000) {
      return;
    }
    if (!force &&
        !completed &&
        last == null &&
        position < const Duration(seconds: 1)) {
      return;
    }
    // Repeated callbacks at the end should not rewrite the same checkpoint.
    if (last == position) return;
    _lastSaved = position;
    unawaited(
      MahubiriPlaybackProgress.save(
        sermon,
        position,
        value.duration,
        completed: completed,
      ).catchError((Object _) {}),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _attempt++;
      _cancelWarmup();
      if (_opening && mounted) {
        setState(() => _opening = false);
      }
      _checkpoint(force: true);
      final player = _controller;
      if (player != null) unawaited(player.pause());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _attempt++;
    _cancelWarmup();
    _checkpoint(force: true);
    final player = _controller;
    if (player != null) {
      player.removeListener(_trackProgress);
      unawaited(player.dispose());
    }
    super.dispose();
  }

  Future<void> _openScripture(String reference) async {
    if (_openingScripture) return;
    final parsed = SermonScripture.tryParse(reference);
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rejea hii haiwezi kufunguliwa moja kwa moja.'),
        ),
      );
      return;
    }
    _openingScripture = true;
    _cancelWarmup();
    if (_opening) {
      _attempt++;
      setState(() => _opening = false);
    }
    try {
      await _controller?.pause();
      _checkpoint(force: true);
      final bookId = await BibleService.resolveBookId(parsed.book);
      final verse = await BibleService.getReferenceVerse(
        bookId: bookId,
        chapterNumber: parsed.chapter,
        verseNumber: parsed.verse,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VerseReadingScreen(
            bookName: verse.bookName,
            chapterNumber: verse.chapterNumber,
            chapterCount: verse.chapterCount,
            initialVerseNumber: verse.verseNumber,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Andiko halikupatikana katika Biblia.')),
        );
      }
    } finally {
      _openingScripture = false;
    }
  }

  Future<void> _pauseForInteraction() async {
    _cancelWarmup();
    if (_opening) {
      _attempt++;
      setState(() => _opening = false);
    }
    try {
      await _controller?.pause();
      _checkpoint(force: true);
    } catch (_) {
      // The player may already have been disposed.
    }
  }

  Widget _video(Sermon sermon) {
    final player = _controller;
    if (player != null && _videoError == null) {
      return _SermonPlayer(
        key: ValueKey(player),
        controller: player,
        fullScreen: _fullScreen,
        onPlay: () => _play(player),
        onRetry: _startVideo,
        onSeek: () => _checkpoint(force: true),
        onFullScreen: () => setState(() => _fullScreen = !_fullScreen),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SermonCover(
                sermon: sermon,
                api: widget.api,
                progress: _resume?.fraction ?? 0,
              ),
              if (_opening)
                const CircularProgressIndicator(color: Colors.white)
              else
                Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: _resume == null
                        ? 'Cheza video'
                        : 'Endelea kutazama',
                    iconSize: 54,
                    color: Colors.white,
                    onPressed: _startVideo,
                    icon: const Icon(Icons.play_arrow_rounded),
                  ),
                ),
            ],
          ),
        ),
        if (_videoError != null)
          MahubiriMessage(message: _videoError!, onRetry: _startVideo),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sermon = _sermon;
    if (_fullScreen && sermon != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _fullScreen = false);
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Center(child: _video(sermon)),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    color: Colors.white,
                    tooltip: 'Toka skrini nzima',
                    onPressed: () => setState(() => _fullScreen = false),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _checkpoint(force: true);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF9F6),
        appBar: AppBar(
          title: const Text(
            'Mahubiri',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          foregroundColor: mahubiriBrown,
          backgroundColor: const Color(0xFFFAF9F6),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Chaguo zaidi',
              onSelected: (choice) async {
                if (choice == 'profile') {
                  await _pauseForInteraction();
                  if (!mounted || !context.mounted) return;
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const MahubiriProfileScreen(),
                    ),
                  );
                  if (mounted) setState(() => _engagementRevision++);
                } else if (choice == 'next' && sermon?.nextEpisode != null) {
                  await _openNext(sermon!.nextEpisode!);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'profile',
                  child: Text('Wasifu wangu'),
                ),
                if (sermon?.nextEpisode != null)
                  const PopupMenuItem(
                    value: 'next',
                    child: Text('Kipindi kinachofuata'),
                  ),
              ],
            ),
          ],
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: mahubiriGold),
              )
            : sermon == null || _error != null
            ? Center(
                child: MahubiriMessage(
                  message: _error ?? 'Mahubiri hayapatikani.',
                  onRetry: _load,
                ),
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _video(sermon),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(15, 16, 15, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MahubiriSermonHeader(sermon: sermon),
                        SermonEngagementPanel(
                          key: ValueKey(_engagementRevision),
                          sermon: sermon,
                          onNavigate: _pauseForInteraction,
                          belowActions: (count, openComments) =>
                              _information(sermon, count, openComments),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _openNext(Sermon next) async {
    await _pauseForInteraction();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SermonDetailScreen(
          sermonId: next.id,
          api: widget.api,
          initialSermon: next,
        ),
      ),
    );
    if (mounted) setState(() => _engagementRevision++);
  }

  Widget _heading(String title) => Text(
    title,
    style: const TextStyle(
      color: mahubiriBrown,
      fontSize: 19,
      fontWeight: FontWeight.w800,
    ),
  );

  Widget _information(Sermon sermon, int? count, VoidCallback? openComments) {
    final next = sermon.nextEpisode;
    const descriptionStyle = TextStyle(
      fontFamily: 'MahubiriDMSans',
      color: mahubiriBrown,
      fontSize: 15,
      height: 1.55,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sermon.description.trim().isNotEmpty) ...[
          _heading('Kuhusu mahubiri'),
          const SizedBox(height: 7),
          LayoutBuilder(
            builder: (context, constraints) {
              final painter = TextPainter(
                text: TextSpan(
                  text: sermon.description,
                  style: descriptionStyle,
                ),
                maxLines: 2,
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout(maxWidth: constraints.maxWidth);
              final overflow = painter.didExceedMaxLines;
              painter.dispose();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sermon.description,
                    style: descriptionStyle,
                    maxLines: _expandedDescription ? null : 2,
                    overflow: _expandedDescription
                        ? TextOverflow.visible
                        : TextOverflow.ellipsis,
                  ),
                  if (overflow)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: mahubiriGold,
                        padding: EdgeInsets.zero,
                        alignment: Alignment.centerLeft,
                      ),
                      onPressed: () => setState(
                        () => _expandedDescription = !_expandedDescription,
                      ),
                      child: Text(
                        _expandedDescription ? 'Soma kidogo' : 'Soma zaidi',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              );
            },
          ),
          const Divider(height: 28, color: Color(0xFFDCD2C5)),
        ],
        if (sermon.scriptures.isNotEmpty) ...[
          _heading('Maandiko yaliyotumika'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final reference in sermon.scriptures)
                ActionChip(
                  avatar: const Icon(
                    Icons.menu_book_outlined,
                    color: mahubiriGold,
                    size: 20,
                  ),
                  label: Text(
                    reference,
                    style: const TextStyle(
                      color: mahubiriBrown,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  backgroundColor: const Color(0xFFF8EFDB),
                  side: BorderSide.none,
                  onPressed: () => _openScripture(reference),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        if (sermon.commentsEnabled)
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF4EFE5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _heading(count == null ? 'Maoni' : 'Maoni $count'),
                const SizedBox(height: 10),
                InkWell(
                  onTap: openComments,
                  borderRadius: BorderRadius.circular(22),
                  child: Row(
                    children: [
                      AnimatedBuilder(
                        animation: MahubiriAccountService.instance,
                        builder: (context, _) {
                          final name =
                              MahubiriAccountService.instance.user?.fullName
                                  .trim() ??
                              '';
                          final initials = name
                              .split(RegExp(r'\s+'))
                              .where((p) => p.isNotEmpty)
                              .take(2)
                              .map((p) => p.characters.first.toUpperCase())
                              .join();
                          return CircleAvatar(
                            backgroundColor: const Color(0xFFEADAB5),
                            foregroundColor: mahubiriBrown,
                            child: initials.isEmpty
                                ? const Icon(Icons.person_outline)
                                : Text(initials),
                          );
                        },
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAF9F6),
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(color: const Color(0xFFD8CFC1)),
                          ),
                          child: const Text(
                            'Andika maoni yakoâ€¦',
                            style: TextStyle(color: mahubiriMuted),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (next != null) ...[
          const Divider(height: 32, color: Color(0xFFDCD2C5)),
          _heading('Kipindi kinachofuata'),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => _openNext(next),
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                SizedBox(
                  width: 135,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SermonCover(sermon: next, api: widget.api),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    next.title,
                    style: const TextStyle(
                      color: mahubiriBrown,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: mahubiriBrown),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SermonPlayer extends StatefulWidget {
  const _SermonPlayer({
    super.key,
    required this.controller,
    required this.fullScreen,
    required this.onPlay,
    required this.onRetry,
    required this.onFullScreen,
    required this.onSeek,
  });
  final VideoPlayerController controller;
  final bool fullScreen;
  final VoidCallback onPlay;
  final VoidCallback onRetry;
  final VoidCallback onFullScreen;
  final VoidCallback onSeek;

  @override
  State<_SermonPlayer> createState() => _SermonPlayerState();
}

class _SermonPlayerState extends State<_SermonPlayer> {
  bool _controls = true;
  bool _playing = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _playing = widget.controller.value.isPlaying;
    widget.controller.addListener(_changed);
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (_playing) {
      _hideTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _controls = false);
      });
    }
  }

  void _changed() {
    final playing = widget.controller.value.isPlaying;
    if (playing == _playing || !mounted) return;
    setState(() {
      _playing = playing;
      _controls = true;
    });
    _scheduleHide();
  }

  void _show() {
    if (mounted) setState(() => _controls = true);
    _scheduleHide();
  }

  Future<void> _seek(int milliseconds) async {
    final player = widget.controller;
    final target = milliseconds
        .clamp(0, player.value.duration.inMilliseconds)
        .toInt();
    _show();
    try {
      await player.seekTo(Duration(milliseconds: target));
      widget.onSeek();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imeshindikana kusogeza video.')),
        );
      }
    }
  }

  Future<void> _settings() async {
    _hideTimer?.cancel();
    final speed = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: const Color(0xFFFAF9F6),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Mipangilio ya video',
                style: TextStyle(
                  fontSize: 20,
                  color: mahubiriBrown,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Ubora: Kiotomatiki',
                style: TextStyle(color: mahubiriMuted),
              ),
              const SizedBox(height: 12),
              const Text(
                'Kasi ya video',
                style: TextStyle(
                  color: mahubiriBrown,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final speed in [0.75, 1.0, 1.25, 1.5, 2.0])
                    ChoiceChip(
                      label: Text('${speed}x'),
                      selected: widget.controller.value.playbackSpeed == speed,
                      onSelected: (_) => Navigator.pop(context, speed),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (speed != null) {
      try {
        await widget.controller.setPlaybackSpeed(speed);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kasi haikuweza kubadilishwa.')),
          );
        }
      }
    }
    if (mounted) _show();
  }

  Widget _circle(
    IconData icon,
    String tooltip,
    VoidCallback action, {
    double size = 38,
  }) => Material(
    color: Colors.black54,
    shape: const CircleBorder(),
    child: IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      color: Colors.white,
      iconSize: size,
      onPressed: action,
      padding: const EdgeInsets.all(8),
    ),
  );

  String _clock(Duration duration) {
    final time = formatSermonDuration(duration);
    return time.length < 5 ? time.padLeft(5, '0') : time;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final maxHeight = widget.fullScreen
            ? constraints.maxHeight
            : maxWidth * 9 / 16;
        final width = maxWidth < maxHeight * 16 / 9
            ? maxWidth
            : maxHeight * 16 / 9;
        return Center(
          child: SizedBox(
            width: width,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.fullScreen ? 0 : 14),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    final duration = value.duration.inMilliseconds;
                    final position = value.position.inMilliseconds
                        .clamp(0, duration)
                        .toDouble();
                    final controls = _controls || !value.isPlaying;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        const ColoredBox(color: Colors.black),
                        if (value.isInitialized)
                          Center(
                            child: AspectRatio(
                              aspectRatio: value.aspectRatio > 0
                                  ? value.aspectRatio
                                  : 16 / 9,
                              child: VideoPlayer(controller),
                            ),
                          ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (controls && value.isPlaying) {
                              _hideTimer?.cancel();
                              setState(() => _controls = false);
                            } else {
                              _show();
                            }
                          },
                          child: const SizedBox.expand(),
                        ),
                        if (value.hasError)
                          Center(
                            child: FilledButton(
                              onPressed: widget.onRetry,
                              child: const Text('Jaribu tena'),
                            ),
                          )
                        else if (value.isBuffering)
                          const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          )
                        else if (controls)
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _circle(
                                  Icons.replay_10,
                                  'Rudi sekunde 10',
                                  () => _seek(
                                    value.position.inMilliseconds - 10000,
                                  ),
                                  size: 30,
                                ),
                                const SizedBox(width: 12),
                                _circle(
                                  value.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  value.isPlaying ? 'Sitisha' : 'Cheza',
                                  () {
                                    if (value.isPlaying) {
                                      unawaited(controller.pause());
                                    } else {
                                      widget.onPlay();
                                    }
                                    _show();
                                  },
                                  size: 44,
                                ),
                                const SizedBox(width: 12),
                                _circle(
                                  Icons.forward_10,
                                  'Sogeza sekunde 10',
                                  () => _seek(
                                    value.position.inMilliseconds + 10000,
                                  ),
                                  size: 30,
                                ),
                              ],
                            ),
                          ),
                        if (controls && !value.hasError)
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              color: Colors.black54,
                              padding: const EdgeInsets.only(left: 8, right: 2),
                              child: Row(
                                children: [
                                  Text(
                                    '${_clock(value.position)} / ${_clock(value.duration)}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                  Expanded(
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 3,
                                        thumbShape: const RoundSliderThumbShape(
                                          enabledThumbRadius: 5,
                                        ),
                                        overlayShape:
                                            const RoundSliderOverlayShape(
                                              overlayRadius: 9,
                                            ),
                                      ),
                                      child: Slider(
                                        value: position,
                                        max: duration > 0
                                            ? duration.toDouble()
                                            : 1,
                                        activeColor: mahubiriGold,
                                        inactiveColor: Colors.white30,
                                        onChanged: duration > 0
                                            ? (v) => _seek(v.round())
                                            : null,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Mipangilio Â· Ubora kiotomatiki',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 36,
                                      minHeight: 44,
                                    ),
                                    onPressed: _settings,
                                    icon: const Icon(
                                      Icons.settings,
                                      color: Colors.white,
                                      size: 21,
                                    ),
                                  ),
                                  if (width >= 350)
                                    const Text(
                                      'Auto',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                      ),
                                    ),
                                  IconButton(
                                    tooltip: widget.fullScreen
                                        ? 'Toka skrini nzima'
                                        : 'Skrini nzima',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 38,
                                      minHeight: 44,
                                    ),
                                    onPressed: widget.onFullScreen,
                                    icon: Icon(
                                      widget.fullScreen
                                          ? Icons.fullscreen_exit
                                          : Icons.fullscreen,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
