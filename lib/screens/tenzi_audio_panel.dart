import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import '../models/tenzi.dart';
import '../services/audio_bible_service.dart';
import '../services/tenzi_audio_catalog.dart';
import '../services/tenzi_audio_download_service.dart';

class TenziAudioPanel extends StatefulWidget {
  const TenziAudioPanel({required this.hymn, super.key});
  final Tenzi hymn;

  @override
  State<TenziAudioPanel> createState() => _TenziAudioPanelState();
}

class _TenziAudioPanelState extends State<TenziAudioPanel> {
  static const brown = Color(0xFF4E342E);
  static const gold = Color(0xFFD4A017);
  final _catalog = TenziAudioCatalog.instance;
  final _downloads = TenziAudioDownloadService.instance;
  late Future<void> _ready;
  bool _loading = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _ready = _initialize();
  }

  Future<void> _initialize() async {
    await _downloads.initialize();
    await audioBibleHandler.initializeHymnPreferences();
  }

  Future<void> _skip(bool forward) async {
    try {
      if (forward) {
        await audioBibleHandler.skipToNext();
      } else {
        await audioBibleHandler.skipToPrevious();
      }
    } catch (error) {
      _message('Imeshindikana kucheza wimbo. Jaribu tena.');
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _play(TenziAudioTrack track) async {
    if (_loading || _deleting) return;
    setState(() => _loading = true);
    try {
      final handler = audioBibleHandler;
      final state = handler.playbackState.value;
      final recoverOffline =
          handler.needsDownloadedHymnSource(track) &&
          (!state.playing ||
              state.processingState != AudioProcessingState.ready);
      if (handler.isHymnLoaded(track) && !recoverOffline) {
        if (state.playing) {
          await handler.pause();
          return;
        }
        // Release the UI loading indicator before the long-lived play future.
        if (mounted) setState(() => _loading = false);
        _startPlayback(handler.togglePlayPause());
      } else {
        final available = await handler.loadHymn(widget.hymn, autoplay: false);
        if (!available) {
          _message('Sauti haipatikani kwa sasa.');
          return;
        }
        if (mounted) setState(() => _loading = false);
        if (handler.isHymnLoaded(track)) _startPlayback(handler.play());
      }
    } catch (error) {
      debugPrint('Tenzi playback failed: $error');
      _message('Imeshindikana kucheza sauti. Jaribu tena.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startPlayback(Future<void> future) {
    future.catchError((Object error) {
      debugPrint('Tenzi playback failed: $error');
      _message('Imeshindikana kucheza sauti. Jaribu tena.');
    });
  }

  Future<void> _download(TenziAudioTrack track) async {
    try {
      if (_downloads.isDownloading(track)) {
        _downloads.cancel(track);
      } else {
        await _downloads.download(track);
        if (_downloads.isDownloaded(track)) {
          _message('Wimbo umepakuliwa.');
        }
      }
    } catch (error) {
      debugPrint('Tenzi download failed: $error');
      _message('Imeshindikana kupakua wimbo. Jaribu tena.');
    }
  }

  Future<void> _delete(TenziAudioTrack track) async {
    if (_loading || _deleting || audioBibleHandler.isHymnLoaded(track)) {
      _message('Chagua sauti nyingine kabla ya kufuta wimbo huu.');
      return;
    }
    setState(() => _deleting = true);
    try {
      if (await _downloads.deleteTrack(track)) {
        _message('Sauti iliyopakuliwa imefutwa.');
      }
    } catch (error) {
      debugPrint('Tenzi deletion failed: $error');
      _message('Imeshindikana kufuta sauti.');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  String _time(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5D9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold.withValues(alpha: 0.25)),
      ),
      child: FutureBuilder<void>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: gold));
          }
          if (snapshot.hasError) {
            return TextButton(
              onPressed: () => setState(() => _ready = _initialize()),
              child: const Text('Imeshindikana kupakia sauti. Jaribu tena.'),
            );
          }
          final track = _catalog.findTrack(widget.hymn.number);
          if (track == null) {
            return const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sauti haipatikani kwa sasa',
                  style: TextStyle(color: brown, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text('Wimbo huu bado hauna rekodi ya sauti.'),
              ],
            );
          }
          return AnimatedBuilder(
            animation: _downloads,
            builder: (context, _) => StreamBuilder<MediaItem?>(
              stream: audioBibleHandler.mediaItem,
              initialData: audioBibleHandler.mediaItem.value,
              builder: (context, media) => StreamBuilder<PlaybackState>(
                stream: audioBibleHandler.playbackState,
                initialData: audioBibleHandler.playbackState.value,
                builder: (context, playback) {
                  final state =
                      playback.data ?? audioBibleHandler.playbackState.value;
                  final active = media.data?.id == track.mediaId;
                  final recoverOffline =
                      audioBibleHandler.needsDownloadedHymnSource(track) &&
                      (!state.playing ||
                          state.processingState != AudioProcessingState.ready);
                  final busy =
                      _loading ||
                      _deleting ||
                      (active &&
                          !recoverOffline &&
                          (state.processingState ==
                                  AudioProcessingState.loading ||
                              state.processingState ==
                                  AudioProcessingState.buffering));
                  final Duration duration =
                      (active ? media.data?.duration : null) ??
                      track.duration ??
                      Duration.zero;
                  final downloading = _downloads.isDownloading(track);
                  final downloaded = _downloads.isDownloaded(track);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.headphones_rounded, color: brown),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Sikiliza wimbo',
                              style: TextStyle(
                                color: brown,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: downloading
                                ? 'Ghairi upakuaji'
                                : downloaded
                                ? 'Imepakuliwa'
                                : 'Pakua wimbo',
                            onPressed: downloaded || _deleting
                                ? null
                                : () => _download(track),
                            icon: Icon(
                              downloading
                                  ? Icons.close
                                  : downloaded
                                  ? Icons.check_circle
                                  : Icons.download_rounded,
                              color: downloaded ? Colors.green : brown,
                            ),
                          ),
                          if (downloaded)
                            IconButton(
                              tooltip: 'Futa sauti iliyopakuliwa',
                              onPressed: active || busy
                                  ? null
                                  : () => _delete(track),
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                        ],
                      ),
                      if (downloading)
                        LinearProgressIndicator(
                          value: _downloads.progress(track),
                          color: gold,
                        ),
                      Text(
                        downloaded
                            ? 'Inapatikana bila intaneti'
                            : 'Inahitaji intaneti',
                        style: const TextStyle(color: brown, fontSize: 12),
                      ),
                      StreamBuilder<Duration>(
                        stream: AudioService.position,
                        initialData: state.updatePosition,
                        builder: (context, position) {
                          final max = duration.inMilliseconds > 0
                              ? duration.inMilliseconds.toDouble()
                              : 1.0;
                          final raw = active
                              ? (position.data ?? state.updatePosition)
                                    .inMilliseconds
                              : 0;
                          final value = raw
                              .toDouble()
                              .clamp(0.0, max)
                              .toDouble();
                          return Column(
                            children: [
                              Slider(
                                activeColor: gold,
                                value: value,
                                max: max,
                                onChanged:
                                    active && !busy && duration > Duration.zero
                                    ? (v) => audioBibleHandler.seek(
                                        Duration(milliseconds: v.round()),
                                      )
                                    : null,
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _time(
                                      Duration(milliseconds: value.round()),
                                    ),
                                  ),
                                  Text(_time(duration)),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Rudi sekunde 10',
                            onPressed: active && !busy
                                ? audioBibleHandler.rewind
                                : null,
                            icon: const Icon(
                              Icons.replay_10_rounded,
                              color: brown,
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: brown,
                              shape: const CircleBorder(),
                              padding: const EdgeInsets.all(16),
                            ),
                            onPressed: busy ? null : () => _play(track),
                            child: busy
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    active && state.playing && !recoverOffline
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 30,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            tooltip: 'Songa mbele sekunde 10',
                            onPressed: active && !busy
                                ? audioBibleHandler.fastForward
                                : null,
                            icon: const Icon(
                              Icons.forward_10_rounded,
                              color: brown,
                            ),
                          ),
                        ],
                      ),
                      if (active) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            IconButton(
                              tooltip: 'Wimbo uliopita wenye sauti',
                              onPressed:
                                  !busy &&
                                      audioBibleHandler.adjacentHymnNumber(
                                            track.number,
                                            forward: false,
                                          ) !=
                                          null
                                  ? () => _skip(false)
                                  : null,
                              icon: const Icon(Icons.skip_previous_rounded),
                            ),
                            IconButton(
                              tooltip: 'Wimbo unaofuata wenye sauti',
                              onPressed:
                                  !busy &&
                                      audioBibleHandler.adjacentHymnNumber(
                                            track.number,
                                            forward: true,
                                          ) !=
                                          null
                                  ? () => _skip(true)
                                  : null,
                              icon: const Icon(Icons.skip_next_rounded),
                            ),
                          ],
                        ),
                        ValueListenableBuilder<TenziPlaybackMode>(
                          valueListenable: audioBibleHandler.hymnMode,
                          builder: (context, mode, _) => Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 5,
                            children: [
                              for (final option in TenziPlaybackMode.values)
                                ChoiceChip(
                                  label: Text(switch (option) {
                                    TenziPlaybackMode.stop => 'Simama',
                                    TenziPlaybackMode.next => 'Endelea',
                                    TenziPlaybackMode.repeat => 'Rudia',
                                  }),
                                  selected: mode == option,
                                  onSelected: busy
                                      ? null
                                      : (_) async {
                                          try {
                                            await audioBibleHandler.setHymnMode(
                                              option,
                                            );
                                          } catch (_) {
                                            _message(
                                              'Imeshindikana kuhifadhi mpangilio.',
                                            );
                                          }
                                        },
                                ),
                            ],
                          ),
                        ),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 5,
                          children: [
                            for (final speed
                                in AudioBibleHandler.supportedSpeeds)
                              ChoiceChip(
                                label: Text('${speed}x'),
                                selected: state.speed == speed,
                                onSelected: busy
                                    ? null
                                    : (_) => audioBibleHandler.setSpeed(speed),
                              ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
