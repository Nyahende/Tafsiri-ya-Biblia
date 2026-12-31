import 'package:flutter/material.dart';

import '../models/sermon.dart';
import 'mahubiri_widgets.dart';

/// The same editorial hierarchy in the feed and playback screen. Only this
/// component uses the dedicated typefaces; the app theme is unchanged.
class MahubiriSermonHeader extends StatelessWidget {
  const MahubiriSermonHeader({
    super.key,
    required this.sermon,
    this.compact = false,
    this.showScriptures = false,
  });

  final Sermon sermon;
  final bool compact;
  final bool showScriptures;

  static const _sans = 'MahubiriDMSans';
  static const _serif = 'MahubiriLora';
  static const _accentSurface = Color(0xFFF6EBD2);
  static const _ochre = Color(0xFF805B12);

  String? get _episode {
    final number = sermon.episodeNumber;
    if (number == null) return null;
    const names = {
      1: 'Kwanza',
      2: 'Pili',
      3: 'Tatu',
      4: 'Nne',
      5: 'Tano',
      6: 'Sita',
      7: 'Saba',
      8: 'Nane',
      9: 'Tisa',
      10: 'Kumi',
    };
    return 'Sehemu ya ${names[number] ?? number}';
  }

  String get _narrator {
    // Some older uploads already include the label in the preacher field.
    return sermon.preacher
        .trim()
        .replaceFirst(RegExp(r'^msimuliaji\s*:\s*', caseSensitive: false), '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final series = sermon.seriesTitle?.trim() ?? '';
    final episode = _episode;
    final narrator = _narrator;
    final references = sermon.scriptures
        .where((s) => s.trim().isNotEmpty)
        .join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          sermon.title,
          style: TextStyle(
            fontFamily: _serif,
            fontWeight: FontWeight.w700,
            color: mahubiriBrown,
            fontSize: compact ? 21 : 26,
            height: 1.22,
            letterSpacing: compact ? -0.25 : -0.45,
          ),
        ),
        if (series.isNotEmpty || episode != null) ...[
          SizedBox(height: compact ? 8 : 11),
          // Wrap instead of truncating the series or episode at narrow widths.
          Wrap(
            spacing: 9,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (series.isNotEmpty)
                Text(
                  series,
                  style: TextStyle(
                    fontFamily: _sans,
                    fontWeight: FontWeight.w700,
                    color: mahubiriBrown,
                    fontSize: compact ? 14 : 15.5,
                    height: 1.35,
                  ),
                ),
              if (episode != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _accentSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    episode,
                    style: TextStyle(
                      fontFamily: _sans,
                      fontSize: compact ? 11.5 : 12,
                      fontWeight: FontWeight.w700,
                      color: _ochre,
                      height: 1.2,
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (narrator.isNotEmpty) ...[
          SizedBox(height: compact ? 6 : 11),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: compact ? 24 : 30,
                height: compact ? 24 : 30,
                decoration: const BoxDecoration(
                  color: _accentSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.mic_none_rounded,
                  color: _ochre,
                  size: compact ? 15 : 19,
                ),
              ),
              SizedBox(width: compact ? 7 : 9),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(
                        text: 'Msimuliaji: ',
                        style: TextStyle(color: mahubiriMuted),
                      ),
                      TextSpan(
                        text: narrator,
                        style: const TextStyle(
                          color: mahubiriBrown,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontFamily: _sans,
                    fontSize: compact ? 13 : 14,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (showScriptures && references.isNotEmpty) ...[
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(Icons.menu_book_outlined, color: _ochre, size: 15),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  references,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: _sans,
                    fontSize: 12.5,
                    height: 1.35,
                    color: mahubiriMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
