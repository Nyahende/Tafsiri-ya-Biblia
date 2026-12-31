import 'dart:async';

import 'package:flutter/material.dart';

import '../models/mahubiri_series.dart';
import '../models/sermon.dart';
import '../services/mahubiri_api.dart';
import '../services/mahubiri_playback_progress.dart';
import '../services/mahubiri_push_service.dart';
import '../services/mahubiri_account_service.dart';
import 'mahubiri_widgets.dart';
import 'mahubiri_sermon_header.dart';
import 'mahubiri_profile_screen.dart';
import 'sermon_engagement_panel.dart';
import 'sermon_detail_screen.dart';

const _paper = Color(0xFFFAF9F6);
const _border = Color(0xFFE7DED2);
const _titleStyle = TextStyle(
  fontFamily: 'MahubiriLora',
  color: mahubiriBrown,
  fontSize: 23,
  fontWeight: FontWeight.w700,
  height: 1.25,
);

/// Independent pagination keeps a long series from hiding standalone sermons.
class _PageData<T> {
  final List<T> items = [];
  int page = 0;
  bool loading = false;
  bool more = true;
  String? error;
  bool failedFirst = false;

  void reset() {
    items.clear();
    page = 0;
    loading = false;
    more = true;
    error = null;
    failedFirst = false;
  }
}

class MahubiriScreen extends StatefulWidget {
  const MahubiriScreen({
    super.key,
    this.api,
    this.accountService,
    this.progressLoader,
  });
  final MahubiriApi? api;
  final MahubiriAccountService? accountService;
  final Future<List<MahubiriPlaybackEntry>> Function()? progressLoader;

  @override
  State<MahubiriScreen> createState() => _MahubiriScreenState();
}

class _MahubiriScreenState extends State<MahubiriScreen> {
  late final _api = widget.api ?? MahubiriApi();
  late final _account =
      widget.accountService ?? MahubiriAccountService.instance;
  final _search = TextEditingController();
  final _series = _PageData<MahubiriSeries>();
  final _standalone = _PageData<Sermon>();
  String _query = '';
  int _generation = 0;
  int _engagementRevision = 0;
  bool _showSearch = false;
  bool _waitingSearch = false;
  Timer? _debounce;
  bool _showAllProgress = false;
  List<MahubiriPlaybackEntry> _progress = [];
  Future<void> _readProgress() async {
    try {
      final entries =
          await (widget.progressLoader ?? MahubiriPlaybackProgress.entries)();
      if (mounted) {
        setState(() => _progress = entries);
      }
    } catch (_) {}
  }

  double _fraction(String id) {
    for (final entry in _progress) {
      if (entry.sermon.id == id) {
        return entry.fraction;
      }
    }
    return 0;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_reload());
    unawaited(_readProgress());
    unawaited(_account.restore().catchError((Object _) {}));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _page<T>(
    _PageData<T> data,
    Future<(List<T>, bool)> Function(int) fetch,
    String Function(T) id, {
    bool replaceFirst = false,
  }) async {
    replaceFirst = replaceFirst || data.failedFirst;
    if (data.loading || (!replaceFirst && !data.more)) {
      return;
    }
    final generation = _generation;
    final target = replaceFirst ? 1 : data.page + 1;
    setState(() {
      data.loading = true;
      data.error = null;
    });
    try {
      final result = await fetch(target);
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        if (replaceFirst) {
          data.items.clear();
        }
        data.failedFirst = false;
        final ids = data.items.map(id).toSet();
        data.items.addAll(result.$1.where((row) => ids.add(id(row))));
        data.page = target;
        data.more = result.$2;
        data.loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        data.loading = false;
        data.failedFirst = replaceFirst;
        data.error = error is MahubiriException
            ? error.message
            : 'Imeshindikana kupakia. Jaribu tena.';
      });
    }
  }

  Future<void> _loadSeries({bool replaceFirst = false}) {
    final query = _query;
    return _page(
      _series,
      (page) async {
        final result = await _api.seriesCatalog(query: query, page: page);
        return (result.items, result.hasMore);
      },
      (row) => row.id,
      replaceFirst: replaceFirst,
    );
  }

  Future<void> _loadStandalone({bool replaceFirst = false}) {
    final query = _query;
    return _page(
      _standalone,
      (page) async {
        final result = await _api.standaloneCatalog(query: query, page: page);
        return (result.items, result.hasMore);
      },
      (row) => row.id,
      replaceFirst: replaceFirst,
    );
  }

  Future<void> _reload() async {
    _debounce?.cancel();
    final generation = ++_generation;
    final query = _search.text.trim();
    setState(() {
      _waitingSearch = false;
      if (query != _query) {
        _series.reset();
        _standalone.reset();
      }
      _query = query;
      _series.loading = true;
      _standalone.loading = true;
    });
    if (query.isEmpty) {
      final (series, standalone) = await (
        _api.cachedSeriesCatalog(),
        _api.cachedStandaloneCatalog(),
      ).wait;
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        if (series != null && _series.items.isEmpty) {
          _series.items.addAll(series.items);
          _series.page = 1;
          _series.more = series.hasMore;
        }
        if (standalone != null && _standalone.items.isEmpty) {
          _standalone.items.addAll(standalone.items);
          _standalone.page = 1;
          _standalone.more = standalone.hasMore;
        }
      });
    }
    if (!mounted || generation != _generation) {
      return;
    }
    setState(() {
      _series.loading = false;
      _standalone.loading = false;
    });
    await Future.wait<void>([
      _loadSeries(replaceFirst: true),
      _loadStandalone(replaceFirst: true),
      _readProgress(),
    ]);
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    ++_generation;
    setState(() => _waitingSearch = true);
    _debounce = Timer(const Duration(milliseconds: 450), _reload);
  }

  void _toggleSearch() {
    if (_showSearch) {
      _search.clear();
      setState(() => _showSearch = false);
      unawaited(_reload());
    } else {
      setState(() => _showSearch = true);
    }
  }

  Future<void> _open(Sermon sermon, {bool resume = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SermonDetailScreen(
          sermonId: sermon.id,
          api: _api,
          initialSermon: sermon,
          resumeImmediately: resume,
        ),
      ),
    );
    if (mounted) {
      setState(() => _engagementRevision++);
      await _readProgress();
    }
  }

  Future<void> _openSeries(MahubiriSeries series) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MahubiriSeriesScreen(
          series: series,
          api: _api,
          accountService: _account,
        ),
      ),
    );
    if (mounted) {
      setState(() => _engagementRevision++);
      await _readProgress();
    }
  }

  Future<void> _profile() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const MahubiriProfileScreen()),
    );
    if (mounted) {
      setState(() => _engagementRevision++);
      await _readProgress();
    }
  }

  Widget _seriesGrid() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
        final width = constraints.maxWidth;
        final columns = largeText || width < 305 ? 1 : (width >= 760 ? 3 : 2);
        const gap = 12.0;
        final cardWidth = (width - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: 14,
          children: [
            for (final series in _series.items)
              SizedBox(
                width: cardWidth,
                child: _SeriesCard(
                  key: ValueKey(series.id),
                  series: series,
                  api: _api,
                  onTap: () => _openSeries(series),
                ),
              ),
          ],
        );
      },
    ),
  );

  List<Widget> _sectionTail<T>(
    _PageData<T> data,
    VoidCallback retry,
    String moreLabel,
  ) {
    if (data.loading) {
      if (data.items.isNotEmpty) {
        return [];
      }
      return const [
        Padding(
          padding: EdgeInsets.all(20),
          child: Center(
            child: CircularProgressIndicator(
              color: mahubiriGold,
              strokeWidth: 2,
            ),
          ),
        ),
      ];
    }
    if (data.error != null) {
      return [MahubiriMessage(message: data.error!, onRetry: retry)];
    }
    if (data.more && data.items.isNotEmpty) {
      return [
        Center(
          child: TextButton(
            onPressed: retry,
            style: TextButton.styleFrom(foregroundColor: mahubiriBrown),
            child: Text(moreLabel),
          ),
        ),
      ];
    }
    return [];
  }

  List<Widget> _content() {
    final noResults =
        !_series.loading &&
        !_standalone.loading &&
        _series.error == null &&
        _standalone.error == null &&
        _series.items.isEmpty &&
        _standalone.items.isEmpty;
    final watching = _query.isEmpty && _progress.isNotEmpty;
    if (noResults && !watching) {
      return [
        MahubiriMessage(
          message: _query.isEmpty
              ? 'Hakuna mahubiri yaliyochapishwa kwa sasa.'
              : 'Hakuna mahubiri yanayolingana na utafutaji wako.',
          onRetry: _reload,
        ),
      ];
    }
    return [
      if (watching) ...[
        const _SectionHeading('Endelea kutazama'),
        for (final entry in _progress.take(
          _showAllProgress ? _progress.length : 3,
        ))
          _ContinueWatchingTile(
            entry: entry,
            api: _api,
            onTap: () => _open(entry.sermon, resume: true),
          ),
        if (_progress.length > 3)
          Center(
            child: TextButton(
              onPressed: () =>
                  setState(() => _showAllProgress = !_showAllProgress),
              child: Text(_showAllProgress ? 'Ona chache' : 'Ona zote'),
            ),
          ),
      ],
      if (_series.items.isNotEmpty ||
          _series.loading ||
          _series.error != null) ...[
        const _SectionHeading('Mfululizo'),
        if (_series.items.isNotEmpty) _seriesGrid(),
        ..._sectionTail(_series, _loadSeries, 'Ona mfululizo zaidi'),
      ],
      if (_standalone.items.isNotEmpty ||
          _standalone.loading ||
          _standalone.error != null) ...[
        const _SectionHeading('Mahubiri mengine'),
        for (final sermon in _standalone.items)
          _SermonCard(
            key: ValueKey(sermon.id),
            sermon: sermon,
            api: _api,
            revision: _engagementRevision,
            progress: _fraction(sermon.id),
            onTap: () => _open(sermon),
            accountService: _account,
          ),
        ..._sectionTail(_standalone, _loadStandalone, 'Ona mahubiri zaidi'),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = _content();
    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        title: const Text(
          'Mahubiri',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        foregroundColor: mahubiriBrown,
        backgroundColor: _paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          ValueListenableBuilder<bool?>(
            valueListenable: MahubiriPushService.enabled,
            builder: (context, enabled, _) {
              if (enabled == null) return const SizedBox.shrink();
              return IconButton(
                tooltip: enabled
                    ? 'Zima arifa za mahubiri'
                    : 'Washa arifa za mahubiri',
                color: mahubiriGold,
                icon: Icon(
                  enabled
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                ),
                onPressed: () async {
                  try {
                    await MahubiriPushService.setEnabled(!enabled);
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Imeshindikana kubadili arifa. Hakiki ruhusa za arifa na intaneti.',
                          ),
                        ),
                      );
                    }
                  }
                },
              );
            },
          ),
          IconButton(
            tooltip: _showSearch ? 'Funga utafutaji' : 'Tafuta mahubiri',
            icon: Icon(
              _showSearch ? Icons.close : Icons.search_rounded,
              color: mahubiriGold,
              size: 28,
            ),
            onPressed: _toggleSearch,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: AnimatedBuilder(
              animation: _account,
              builder: (context, _) {
                final name = _account.user?.fullName.trim() ?? '';
                final parts = name
                    .split(RegExp(r'\s+'))
                    .where((p) => p.isNotEmpty);
                final initials = parts
                    .take(2)
                    .map((p) => p.characters.first.toUpperCase())
                    .join();
                return IconButton(
                  tooltip: 'Wasifu',
                  onPressed: _profile,
                  icon: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFFFF5D9),
                      border: Border.all(color: mahubiriGold),
                    ),
                    alignment: Alignment.center,
                    child: initials.isEmpty
                        ? const Icon(Icons.person_outline, color: mahubiriBrown)
                        : Text(
                            initials,
                            style: const TextStyle(
                              color: mahubiriBrown,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: TextField(
                controller: _search,
                autofocus: true,
                onChanged: _onSearch,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _reload(),
                decoration: InputDecoration(
                  hintText: 'Tafuta mfululizo, mahubiri au andiko',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'Futa utafutaji',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _search.clear();
                      _reload();
                    },
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _border),
                  ),
                ),
              ),
            ),
          Expanded(
            child: _waitingSearch
                ? const Center(
                    child: CircularProgressIndicator(color: mahubiriGold),
                  )
                : RefreshIndicator(
                    onRefresh: _reload,
                    child: ListView.builder(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 28),
                      itemCount: items.length,
                      itemBuilder: (context, index) => items[index],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 13),
    child: Text(label, style: _titleStyle),
  );
}

class _SeriesArtwork extends StatelessWidget {
  const _SeriesArtwork({required this.series, required this.api});
  final MahubiriSeries series;
  final MahubiriApi api;

  @override
  Widget build(BuildContext context) {
    final cover = series.cover;
    if (cover != null && cover.hasThumbnail) {
      return SermonCover(sermon: cover, api: api, showDuration: false);
    }
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4E342E), Color(0xFF966B2B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.video_library_outlined,
            color: Colors.white.withValues(alpha: .88),
            size: 38,
          ),
        ),
      ),
    );
  }
}

class _SeriesCard extends StatelessWidget {
  const _SeriesCard({
    super.key,
    required this.series,
    required this.api,
    required this.onTap,
  });
  final MahubiriSeries series;
  final MahubiriApi api;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: _border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SeriesArtwork(series: series, api: api),
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 12, 9, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        series.title,
                        style: _titleStyle.copyWith(fontSize: 16.5),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        series.episodeCount == 1
                            ? 'Kipindi 1'
                            : 'Vipindi ${series.episodeCount}',
                        style: const TextStyle(
                          fontFamily: 'MahubiriDMSans',
                          color: mahubiriMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: mahubiriGold,
                  size: 20,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// An episode picker, independent of the number of sermons on the first feed page.
class MahubiriSeriesScreen extends StatefulWidget {
  const MahubiriSeriesScreen({
    super.key,
    required this.series,
    required this.api,
    this.accountService,
  });
  final MahubiriSeries series;
  final MahubiriApi api;
  final MahubiriAccountService? accountService;

  @override
  State<MahubiriSeriesScreen> createState() => _MahubiriSeriesScreenState();
}

class _MahubiriSeriesScreenState extends State<MahubiriSeriesScreen> {
  final _data = _PageData<Sermon>();
  int _generation = 0;
  int _revision = 0;
  bool _expanded = false;
  List<MahubiriPlaybackEntry> _progress = [];
  Future<void> _readProgress() async {
    try {
      final entries = await MahubiriPlaybackProgress.entries();
      if (mounted) {
        setState(() => _progress = entries);
      }
    } catch (_) {}
  }

  double _fraction(String id) {
    for (final entry in _progress) {
      if (entry.sermon.id == id) {
        return entry.fraction;
      }
    }
    return 0;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load(reset: true));
    unawaited(_readProgress());
  }

  Future<void> _load({bool reset = false}) async {
    reset = reset || _data.failedFirst;
    if (!reset && (_data.loading || !_data.more)) {
      return;
    }
    if (reset) {
      ++_generation;
    }
    final generation = _generation;
    setState(() {
      _data.loading = true;
      _data.error = null;
    });
    try {
      if (reset && _data.items.isEmpty) {
        final cached = await widget.api.cachedSeriesEpisodes(widget.series.id);
        if (!mounted || generation != _generation) {
          return;
        }
        if (cached != null) {
          setState(() {
            _data.items.addAll(cached.items);
            _data.page = 1;
            _data.more = cached.hasMore;
          });
        }
      }
      final result = await widget.api.seriesEpisodes(
        widget.series.id,
        page: reset ? 1 : _data.page + 1,
      );
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        if (reset) {
          _data.items.clear();
        }
        _data.failedFirst = false;
        final ids = _data.items.map((row) => row.id).toSet();
        _data.items.addAll(result.items.where((row) => ids.add(row.id)));
        _data.page = reset ? 1 : _data.page + 1;
        _data.more = result.hasMore;
        _data.loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _data.loading = false;
        _data.failedFirst = reset;
        _data.error = error is MahubiriException
            ? error.message
            : 'Vipindi havikuweza kupakiwa.';
      });
    }
  }

  Future<void> _open(Sermon episode) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SermonDetailScreen(
          sermonId: episode.id,
          api: widget.api,
          initialSermon: episode,
        ),
      ),
    );
    if (mounted) {
      setState(() => _revision++);
      await _readProgress();
    }
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: _SeriesArtwork(series: widget.series, api: widget.api),
        ),
        const SizedBox(height: 17),
        Text(widget.series.title, style: _titleStyle.copyWith(fontSize: 27)),
        if (widget.series.description.trim().isNotEmpty) ...[
          const SizedBox(height: 9),
          Text(
            widget.series.description,
            maxLines: _expanded ? null : 4,
            overflow: _expanded ? null : TextOverflow.ellipsis,
            style: const TextStyle(
              color: mahubiriMuted,
              height: 1.45,
              fontSize: 14.5,
            ),
          ),
          if (widget.series.description.length > 140)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(_expanded ? 'Soma kidogo' : 'Soma zaidi'),
              ),
            ),
        ],
        const SizedBox(height: 16),
        const Divider(color: _border, height: 1),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      _header(),
      const _SectionHeading('Vipindi'),
      if (_data.items.isEmpty && !_data.loading && _data.error == null)
        MahubiriMessage(
          message: 'Hakuna vipindi vinavyopatikana.',
          onRetry: () => _load(reset: true),
        ),
      for (final episode in _data.items)
        _EpisodeTile(
          key: ValueKey(episode.id),
          episode: episode,
          api: widget.api,
          accountService: widget.accountService,
          revision: _revision,
          progress: _fraction(episode.id),
          onTap: () => _open(episode),
        ),
      if (_data.loading && _data.items.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator(color: mahubiriGold)),
        ),
      if (_data.error != null)
        MahubiriMessage(message: _data.error!, onRetry: () => _load()),
      if (_data.more &&
          !_data.loading &&
          _data.error == null &&
          _data.items.isNotEmpty)
        Center(
          child: TextButton(
            onPressed: () => _load(),
            child: const Text('Ona vipindi zaidi'),
          ),
        ),
    ];
    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        title: const Text(
          'Mfululizo',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: _paper,
        foregroundColor: mahubiriBrown,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 28),
          itemCount: items.length,
          itemBuilder: (_, index) => items[index],
        ),
      ),
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    super.key,
    required this.episode,
    required this.api,
    required this.revision,
    required this.onTap,
    this.accountService,
    this.progress = 0,
  });
  final Sermon episode;
  final MahubiriApi api;
  final MahubiriAccountService? accountService;
  final int revision;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final largeText =
                    MediaQuery.textScalerOf(context).scale(14) > 19;
                final cover = ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: SermonCover(
                    sermon: episode,
                    api: api,
                    progress: progress,
                  ),
                );
                final text = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (episode.episodeNumber != null)
                      Text(
                        'Sehemu ya ${episode.episodeNumber}',
                        style: const TextStyle(
                          color: mahubiriMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      episode.title,
                      style: _titleStyle.copyWith(fontSize: 17),
                    ),
                    if (episode.scriptures.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        episode.scriptures.join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: mahubiriMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                );
                if (largeText || constraints.maxWidth < 280) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [cover, const SizedBox(height: 8), text],
                  );
                }
                return Row(
                  children: [
                    SizedBox(width: constraints.maxWidth * .41, child: cover),
                    const SizedBox(width: 12),
                    Expanded(child: text),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: mahubiriGold,
                      size: 20,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        SermonEngagementPanel(
          key: ValueKey('${episode.id}-$revision'),
          sermon: episode,
          feed: true,
          onNavigate: () async {},
          accountService: accountService,
        ),
        const Divider(color: _border, height: 14),
      ],
    ),
  );
}

class _SermonCard extends StatelessWidget {
  const _SermonCard({
    super.key,
    required this.sermon,
    required this.api,
    required this.onTap,
    required this.revision,
    this.accountService,
    this.progress = 0,
  });
  final Sermon sermon;
  final MahubiriApi api;
  final VoidCallback onTap;
  final int revision;
  final double progress;
  final MahubiriAccountService? accountService;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(11, 8, 11, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(15),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SermonCover(sermon: sermon, api: api, progress: progress),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(7, 9, 7, 0),
            child: InkWell(
              onTap: onTap,
              child: MahubiriSermonHeader(
                sermon: sermon,
                compact: true,
                showScriptures: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: SermonEngagementPanel(
              key: ValueKey('${sermon.id}-$revision'),
              sermon: sermon,
              feed: true,
              onNavigate: () async {},
              accountService: accountService,
            ),
          ),
          const Divider(height: 22, color: Color(0xFFDCD2C5)),
        ],
      ),
    );
  }
}

class _ContinueWatchingTile extends StatelessWidget {
  const _ContinueWatchingTile({
    required this.entry,
    required this.api,
    required this.onTap,
  });
  final MahubiriPlaybackEntry entry;
  final MahubiriApi api;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cover = ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: SermonCover(
                  sermon: entry.sermon,
                  api: api,
                  progress: entry.fraction,
                ),
              );
              final details = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.sermon.title,
                    style: _titleStyle.copyWith(fontSize: 16),
                  ),
                  if (entry.sermon.displayEpisodeLabel.isNotEmpty)
                    Text(
                      entry.sermon.displayEpisodeLabel,
                      style: const TextStyle(
                        color: mahubiriMuted,
                        fontSize: 12,
                      ),
                    ),
                  const SizedBox(height: 5),
                  Text(
                    'Endelea ${formatSermonDuration(entry.position)} / ${formatSermonDuration(entry.duration)}',
                    style: const TextStyle(
                      color: mahubiriBrown,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              );
              if (constraints.maxWidth < 260 ||
                  MediaQuery.textScalerOf(context).scale(14) > 19) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [cover, const SizedBox(height: 8), details],
                );
              }
              return Row(
                children: [
                  SizedBox(width: constraints.maxWidth * .42, child: cover),
                  const SizedBox(width: 12),
                  Expanded(child: details),
                  const Icon(Icons.play_circle_outline, color: mahubiriGold),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
