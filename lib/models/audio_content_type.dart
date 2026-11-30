/// Identifies the type of content handled by the shared audio player.
enum AudioContentType {
  none,
  bibleChapter,
  hymn;

  /// Determines the content type from an existing media identifier.
  static AudioContentType fromMediaId(String? mediaId) {
    if (mediaId == null || mediaId.isEmpty) {
      return AudioContentType.none;
    }

    final parts = mediaId.split('|');

    if (parts.length == 3 && parts.first == 'audio') {
      final chapter = int.tryParse(parts[2]);

      if (parts[1].isNotEmpty && chapter != null && chapter > 0) {
        return AudioContentType.bibleChapter;
      }
    }

    if (parts.length == 2 && parts.first == 'tenzi') {
      final number = int.tryParse(parts[1]);

      if (number != null && number > 0) {
        return AudioContentType.hymn;
      }
    }

    return AudioContentType.none;
  }
}
