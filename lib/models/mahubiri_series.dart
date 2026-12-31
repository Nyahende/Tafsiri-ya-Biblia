import 'sermon.dart';

/// Public preview of a series. Count and cover come from the server, not the
/// current page of the old sermon feed.
class MahubiriSeries {
  const MahubiriSeries({
    required this.id,
    required this.title,
    required this.description,
    required this.episodeCount,
    required this.cover,
  });

  final String id;
  final String title;
  final String description;
  final int episodeCount;
  final Sermon? cover;

  Map<String, dynamic> toPreviewJson() => {
    'id': id,
    'title': title,
    'description': description,
    'episode_count': episodeCount,
    'cover': cover?.toPreviewJson(),
  };

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  factory MahubiriSeries.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final count = json['episode_count'];
    final cover = json['cover'];
    if (id is! String ||
        !_uuid.hasMatch(id) ||
        title is! String ||
        title.trim().isEmpty ||
        count is! int ||
        count < 1) {
      throw const FormatException('Invalid series');
    }
    return MahubiriSeries(
      id: id,
      title: title,
      description: json['description'] as String? ?? '',
      episodeCount: count,
      cover: cover is Map
          ? Sermon.fromJson(Map<String, dynamic>.from(cover))
          : null,
    );
  }
}

class MahubiriSeriesPage {
  const MahubiriSeriesPage({required this.items, required this.hasMore});

  final List<MahubiriSeries> items;
  final bool hasMore;

  factory MahubiriSeriesPage.fromJson(Map<String, dynamic> json) {
    final results = json['results'];
    if (results is! List) {
      throw const FormatException('Invalid series catalog');
    }
    return MahubiriSeriesPage(
      items: List.unmodifiable(
        results.map(
          (row) =>
              MahubiriSeries.fromJson(Map<String, dynamic>.from(row as Map)),
        ),
      ),
      hasMore: json['next'] is String && (json['next'] as String).isNotEmpty,
    );
  }
}
