import 'package:audio_service/audio_service.dart';

import '../models/tenzi.dart';
import 'tenzi_audio_catalog.dart';

/// Creates media metadata for the shared audio player.
///
/// Hymn metadata remains independent of Bible chapter metadata.
MediaItem createTenziMediaItem({
  required Tenzi hymn,
  required TenziAudioTrack track,
}) {
  if (hymn.number != track.number) {
    throw ArgumentError('The hymn number does not match the audio recording.');
  }

  final title = hymn.title.trim();

  if (title.isEmpty) {
    throw ArgumentError('The hymn title cannot be empty.');
  }

  return MediaItem(
    id: track.mediaId,
    album: 'Tenzi za Rohoni',
    title: '${hymn.displayNumber} - $title',
    artist: 'Jifunze Biblia',
    duration: track.duration,
    playable: true,
    extras: <String, dynamic>{
      'contentType': 'hymn',
      'hymnNumber': hymn.number,
      'hymnTitle': title,
      'audioUrl': track.audioUrl,
      'remotePath': track.remotePath,
      'bytes': track.bytes,
      'sha256': track.sha256,
    },
  );
}
