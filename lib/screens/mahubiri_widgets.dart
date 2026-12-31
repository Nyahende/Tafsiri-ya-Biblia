import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/sermon.dart';
import '../services/mahubiri_api.dart';
import '../services/mahubiri_thumbnail_cache.dart';

const mahubiriBrown = Color(0xFF4E342E);
const mahubiriGold = Color(0xFFD4A017);
const mahubiriMuted = Color(0xFF795548);

class MahubiriMessage extends StatelessWidget {
  const MahubiriMessage({
    super.key,
    required this.message,
    required this.onRetry,
  });
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      children: [
        const Icon(
          Icons.ondemand_video_outlined,
          size: 44,
          color: mahubiriMuted,
        ),
        const SizedBox(height: 16),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: mahubiriBrown),
        ),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: onRetry, child: const Text('Jaribu tena')),
      ],
    ),
  );
}

/// Stable stream per URL; cached JPEG paints immediately without a fade.
class CachedSermonImage extends StatefulWidget {
  const CachedSermonImage({
    super.key,
    required this.sermon,
    required this.api,
    required this.fallback,
  });
  final Sermon sermon;
  final MahubiriApi api;
  final Widget fallback;

  @override
  State<CachedSermonImage> createState() => _CachedSermonImageState();
}

class _CachedSermonImageState extends State<CachedSermonImage> {
  Uri? _uri;
  Stream<Uint8List?>? _stream;

  @override
  void initState() {
    super.initState();
    _configure();
  }

  @override
  void didUpdateWidget(covariant CachedSermonImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _configure();
  }

  void _configure() {
    Uri? next;
    try {
      if (widget.sermon.hasThumbnail) {
        next = widget.api.thumbnailUri(widget.sermon);
      }
    } catch (_) {}
    if (next == _uri) return;
    _uri = next;
    _stream = next == null ? null : MahubiriThumbnailCache.watch(next);
  }

  @override
  Widget build(BuildContext context) {
    final uri = _uri;
    if (uri == null) return widget.fallback;
    return StreamBuilder<Uint8List?>(
      key: ValueKey(uri),
      stream: _stream,
      initialData: MahubiriThumbnailCache.peek(uri),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        Widget networkCover() => Image.network(
          uri.toString(),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          frameBuilder: (context, child, frame, sync) =>
              frame == null && !sync ? widget.fallback : child,
          errorBuilder: (context, error, stack) {
            debugPrint('Mahubiri thumbnail error: $error');
            return widget.fallback;
          },
        );
        if (bytes == null) {
          return networkCover();
        }
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => networkCover(),
        );
      },
    );
  }
}

class SermonCover extends StatelessWidget {
  const SermonCover({
    super.key,
    required this.sermon,
    required this.api,
    this.showDuration = true,
    this.progress = 0,
  });
  final Sermon sermon;
  final MahubiriApi api;
  final bool showDuration;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: const Color(0xFFEAE0D0),
      alignment: Alignment.center,
      child: const Icon(
        Icons.play_circle_outline,
        color: mahubiriBrown,
        size: 48,
      ),
    );
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedSermonImage(sermon: sermon, api: api, fallback: fallback),
          if (showDuration)
            Positioned(
              right: 10,
              bottom: progress > 0 ? 13 : 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  sermon.durationLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (progress > 0 && progress < 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: Colors.black54,
                color: mahubiriGold,
                semanticsLabel: 'Maendeleo ya kutazama',
              ),
            ),
        ],
      ),
    );
  }
}
