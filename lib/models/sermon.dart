class Sermon {
  const Sermon({
    required this.id,
    required this.title,
    required this.description,
    required this.preacher,
    required this.seriesId,
    required this.seriesTitle,
    required this.episodeNumber,
    required this.scriptures,
    required this.durationSeconds,
    required this.hasThumbnail,
    required this.commentsEnabled,
    this.nextEpisode,
    this.likeCount,
    this.commentCount,
  });

  final String id;
  final String title;
  final String description;
  final String preacher;
  final String? seriesId;
  final String? seriesTitle;
  final int? episodeNumber;
  final List<String> scriptures;
  final int durationSeconds;
  final bool hasThumbnail;
  final bool commentsEnabled;
  final Sermon? nextEpisode;
  final int? likeCount;
  final int? commentCount;

  static int? _count(Object? raw) => raw is int && raw >= 0 ? raw : null;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  factory Sermon.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final seconds = json['duration_seconds'];
    if (id is! String ||
        !_uuid.hasMatch(id) ||
        title is! String ||
        title.trim().isEmpty ||
        seconds is! num ||
        !seconds.isFinite ||
        seconds <= 0) {
      throw const FormatException('Invalid sermon');
    }
    final series = json['series'];
    final references = json['scriptures'];
    final episode = json['episode_number'];
    final next = json['next_episode'];
    return Sermon(
      id: id,
      title: title,
      description: json['description'] as String? ?? '',
      preacher: json['preacher'] as String? ?? '',
      seriesId: series is Map ? series['id'] as String? : null,
      seriesTitle: series is Map ? series['title'] as String? : null,
      episodeNumber: episode is int ? episode : null,
      scriptures: List.unmodifiable(
        references is List ? references.whereType<String>() : <String>[],
      ),
      durationSeconds: seconds.ceil(),
      hasThumbnail:
          json['thumbnail_url'] is String &&
          (json['thumbnail_url'] as String).isNotEmpty,
      commentsEnabled: json['comments_enabled'] == true,
      likeCount: _count(json['like_count']),
      commentCount: _count(json['comment_count']),
      nextEpisode: next is Map
          ? Sermon.fromJson(Map<String, dynamic>.from(next))
          : null,
    );
  }

  /// Public display metadata only. Never persists playback URLs or credentials.
  Map<String, dynamic> toPreviewJson({bool includeNext = false}) => {
    'id': id,
    'title': title,
    'description': description,
    'preacher': preacher,
    'series': seriesId == null ? null : {'id': seriesId, 'title': seriesTitle},
    'episode_number': episodeNumber,
    'scriptures': scriptures,
    'duration_seconds': durationSeconds,
    'thumbnail_url': hasThumbnail ? 'available' : null,
    'comments_enabled': commentsEnabled,
    if (likeCount != null) 'like_count': likeCount,
    if (commentCount != null) 'comment_count': commentCount,
    if (includeNext && nextEpisode != null)
      'next_episode': nextEpisode!.toPreviewJson(),
  };

  String get durationLabel =>
      formatSermonDuration(Duration(seconds: durationSeconds));

  String get displayEpisodeLabel => [
    if (seriesTitle != null && seriesTitle!.isNotEmpty) seriesTitle!,
    if (episodeNumber != null) 'Sehemu ya $episodeNumber',
  ].join(' · ');

  String get episodeLabel => [
    if (seriesTitle != null && seriesTitle!.isNotEmpty) seriesTitle!,
    if (episodeNumber != null) 'Kipindi $episodeNumber',
  ].join(' · ');
}

String formatSermonDuration(Duration duration) {
  final seconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final minutes = (seconds ~/ 60) % 60;
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return seconds >= 3600
      ? '${seconds ~/ 3600}:${minutes.toString().padLeft(2, '0')}:$rest'
      : '$minutes:$rest';
}

class SermonPage {
  const SermonPage({required this.items, required this.hasMore});
  final List<Sermon> items;
  final bool hasMore;

  factory SermonPage.fromJson(Map<String, dynamic> json) {
    final results = json['results'];
    if (results is! List) throw const FormatException('Invalid catalog');
    return SermonPage(
      items: List.unmodifiable(
        results.map(
          (item) => Sermon.fromJson(Map<String, dynamic>.from(item as Map)),
        ),
      ),
      hasMore: json['next'] is String && (json['next'] as String).isNotEmpty,
    );
  }
}

/// A studio reference such as "1 Samweli 16:1" or "Zaburi 51:16–17".
class SermonScripture {
  const SermonScripture(this.book, this.chapter, this.verse);
  final String book;
  final int chapter;
  final int verse;

  static SermonScripture? tryParse(String text) {
    final match = RegExp(
      r'^(.+?)\s+(\d+)\s*:\s*(\d+)(?:\s*[-–—]\s*\d+)?$',
    ).firstMatch(text.trim());
    if (match == null) return null;
    final chapter = int.tryParse(match[2]!);
    final verse = int.tryParse(match[3]!);
    if (chapter == null || chapter < 1 || verse == null || verse < 1) {
      return null;
    }
    return SermonScripture(match[1]!.trim(), chapter, verse);
  }
}
