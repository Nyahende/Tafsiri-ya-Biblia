import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/sermon.dart';
import '../services/mahubiri_account_service.dart';
import '../services/mahubiri_catalog_cache.dart';
import '../services/mahubiri_engagement_batch.dart';
import '../services/mahubiri_comment_preview.dart';
import 'mahubiri_account_form.dart';
import 'mahubiri_comments_screen.dart';
import 'mahubiri_widgets.dart';

class SermonEngagementPanel extends StatefulWidget {
  const SermonEngagementPanel({
    super.key,
    required this.sermon,
    required this.onNavigate,
    this.feed = false,
    this.belowActions,
    this.accountService,
  });
  final Sermon sermon;
  final Future<void> Function() onNavigate;
  final bool feed;
  final MahubiriAccountService? accountService;
  final Widget Function(int? commentCount, VoidCallback? openComments)?
  belowActions;
  @override
  State<SermonEngagementPanel> createState() => _SermonEngagementPanelState();
}

class _SermonEngagementPanelState extends State<SermonEngagementPanel>
    with SingleTickerProviderStateMixin {
  late final _service =
      widget.accountService ?? MahubiriAccountService.instance;
  Map<String, dynamic>? _summary;
  bool _busy = false;
  bool _error = false;
  int? _accountId;
  bool _refreshAccount = false;
  bool _likeSyncing = false;
  bool _summaryIsPrivate = false;
  bool? _desiredLike;
  bool _commentsOpen = false;
  int? _liveCommentCount;
  bool _refreshAfterLike = false;
  int? _cachedLikes;
  int? _cachedComments;
  String? get _countKey {
    const origin = String.fromEnvironment('MAHUBIRI_API_BASE');
    if (origin.isEmpty) {
      return null;
    }
    return 'counts:$origin:${widget.sermon.id}';
  }

  Future<void> _readCounts() async {
    final key = _countKey;
    if (key == null || _hasCatalogCounts) {
      return;
    }
    final data = await MahubiriCatalogCache.read(key);
    if (!mounted || data == null || _summary != null) {
      return;
    }
    setState(() {
      _cachedLikes = data['likes'] is int ? data['likes'] as int : null;
      _cachedComments = data['comments'] is int
          ? data['comments'] as int
          : null;
    });
  }

  void _rememberCounts(Map<String, dynamic> summary) {
    final key = _countKey;
    final likes = summary['like_count'];
    final comments = summary['comment_count'];
    if (key == null ||
        likes is! int ||
        comments is! int ||
        likes < 0 ||
        comments < 0) {
      return;
    }
    _cachedLikes = likes;
    _cachedComments = comments;
    // Only anonymous aggregate counts, never account or liked/saved state.
    unawaited(
      MahubiriCatalogCache.write(key, {'likes': likes, 'comments': comments}),
    );
  }

  late final AnimationController _heartController;
  late final Animation<double> _heartScale;

  void _accountChanged() {
    final id = _service.user?.id;
    if (id == _accountId) return;
    _accountId = id;
    if (!mounted) return;
    setState(() {
      _summary = null;
      _desiredLike = null;
    });
    if (_busy || _likeSyncing) {
      _refreshAccount = true;
    } else {
      _load();
    }
  }

  void _finish() {
    if (!mounted) return;
    setState(() => _busy = false);
    if (_refreshAccount) {
      _refreshAccount = false;
      _load();
    }
  }

  @override
  void dispose() {
    _heartController.dispose();
    _service.removeListener(_accountChanged);
    super.dispose();
  }

  String get _base => '/api/v1/mahubiri/sermons/${widget.sermon.id}/';
  bool get _hasCatalogCounts =>
      widget.sermon.likeCount != null && widget.sermon.commentCount != null;
  bool get _confirmedLiked => _summary?['liked'] == true;
  bool get _liked => _desiredLike ?? _confirmedLiked;
  int? get _likeCount {
    final count = (_summary?['like_count'] as num?)?.toInt();
    if (count == null) return widget.sermon.likeCount ?? _cachedLikes;
    if (_liked == _confirmedLiked) return count;
    final updated = count + (_liked ? 1 : -1);
    return updated < 0 ? 0 : updated;
  }

  int? get _commentCount =>
      _liveCommentCount ??
      (_summary?['comment_count'] as num?)?.toInt() ??
      widget.sermon.commentCount ??
      _cachedComments;
  bool get _saved => _summary?['saved'] == true;
  bool get _commentsEnabled =>
      _summary?['comments_enabled'] as bool? ?? widget.sermon.commentsEnabled;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 1.36,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 42,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.36,
          end: 0.92,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 0.92,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 28,
      ),
    ]).animate(_heartController);
    _accountId = _service.user?.id;
    _service.addListener(_accountChanged);
    unawaited(_readCounts());
    _load();
    _warmComments();
  }

  @override
  void didUpdateWidget(covariant SermonEngagementPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sermon.commentCount != widget.sermon.commentCount) {
      _warmComments();
    }
  }

  void _warmComments() {
    // Only prefetch the open video, not every item in a long feed.
    if (!widget.feed &&
        widget.sermon.commentsEnabled &&
        (widget.sermon.commentCount ?? 0) > 0) {
      unawaited(MahubiriCommentPreview.warm(_service, widget.sermon.id));
    }
  }

  Future<Map<String, dynamic>> _getSummary() async {
    _summaryIsPrivate = false;
    try {
      await _service.restore();
    } catch (_) {
      // Public counts are available even if account restoration fails.
    }
    final account = _service.user?.id;
    if (_hasCatalogCounts) {
      try {
        final result = await MahubiriEngagementBatch.read(
          _service,
          widget.sermon.id,
        );
        if (_service.user?.id != account) {
          throw StateError('Account changed');
        }
        _summaryIsPrivate = account != null;
        return result;
      } on AccountException catch (error) {
        // Rolling deployment: old servers may not have the batch endpoint.
        if (error.status != 404) {
          rethrow;
        }
      }
    }
    if (account != null) {
      try {
        final result = await _service.privateRequest(
          'GET',
          '${_base}engagement/',
        );
        if (_service.user?.id == account) {
          _summaryIsPrivate = true;
          return result;
        }
      } catch (_) {
        // Guest/public fallback must not be interpreted as private state.
      }
    }
    return _service.publicRequest('${_base}engagement/');
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = false;
    });
    try {
      final summary = await _getSummary();
      _rememberCounts(summary);
      if (mounted && !_refreshAccount) {
        setState(() {
          _summary = summary;
          if (!_commentsOpen) _liveCommentCount = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _summary = null;
          _error = true;
        });
      }
    } finally {
      _finish();
    }
  }

  void _bounceHeart() {
    if (!MediaQuery.disableAnimationsOf(context)) {
      _heartController.forward(from: 0);
    }
  }

  void _like() {
    if (_busy) return;
    // Never assume an anonymous or unavailable summary is the user's state.
    if (_service.user?.registrationConfirmed != true ||
        _summary == null ||
        !_summaryIsPrivate) {
      if (!_likeSyncing) unawaited(_toggle('like'));
      return;
    }
    final desired = !_liked;
    setState(() => _desiredLike = desired);
    if (desired) _bounceHeart();
    if (!_likeSyncing) unawaited(_syncLike());
  }

  Future<void> _syncLike() async {
    final account = _service.user?.id;
    if (account == null || _likeSyncing) return;
    setState(() => _likeSyncing = true);
    try {
      // Only one mutation at a time. A second tap updates the UI immediately,
      // and the loop sends the latest intent once the previous request ends.
      final path = '${_base}like/';
      while (_service.user?.id == account && !_refreshAccount) {
        final desired = _desiredLike;
        if (desired == null || desired == _confirmedLiked) {
          _desiredLike = null;
          break;
        }
        final result = await _service.privateRequest(
          desired ? 'PUT' : 'DELETE',
          path,
        );
        if (_service.user?.id != account || _refreshAccount) return;
        if (result['liked'] != desired) {
          throw StateError('Unexpected like response');
        }
        _rememberCounts(result);
        _summary = result;
        _error = false;
        if (_desiredLike == desired) _desiredLike = null;
        if (mounted) setState(() {});
        // Even after leaving the screen, finish syncing the last tap.
      }
    } catch (e) {
      if (mounted && _service.user?.id == account && !_refreshAccount) {
        // Roll back the optimistic heart, then reconcile an ambiguous failure.
        setState(() {
          _desiredLike = null;
          _refreshAfterLike = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AccountException
                  ? e.message
                  : 'Kitendo hakikukamilika. Jaribu tena.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        final refresh = _refreshAccount || _refreshAfterLike;
        setState(() {
          _likeSyncing = false;
          _desiredLike = null;
          _refreshAccount = false;
          _refreshAfterLike = false;
        });
        if (refresh) unawaited(_load());
      }
    }
  }

  Future<void> _toggle(String action) async {
    if (_busy || _likeSyncing) return;
    setState(() => _busy = true);
    try {
      if (_service.user == null) {
        await widget.onNavigate();
        if (!mounted) return;
      }
      if (!await requireMahubiriAccount(context, accountService: _service) ||
          !mounted) {
        return;
      }
      // Re-read after login to avoid overwriting a saved/liked remote state
      // based on the anonymous state shown before authentication.
      final summary = await _service.privateRequest(
        'GET',
        '${_base}engagement/',
      );
      final enabled = summary[action == 'like' ? 'liked' : 'saved'] == true;
      final result = await _service.privateRequest(
        enabled ? 'DELETE' : 'PUT',
        '$_base$action/',
      );
      _rememberCounts(result);
      if (mounted && !_refreshAccount) {
        setState(() {
          _summary = result;
          _error = false;
          _summaryIsPrivate = true;
        });
        if (action == 'like' && result['liked'] == true) _bounceHeart();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AccountException
                  ? e.message
                  : 'Kitendo hakikukamilika. Jaribu tena.',
            ),
          ),
        );
      }
    } finally {
      _finish();
    }
  }

  Future<void> _comments() async {
    if (!_commentsEnabled || _commentsOpen) return;
    setState(() => _commentsOpen = true);
    if (_hasCatalogCounts && (_commentCount ?? 0) > 0) {
      unawaited(MahubiriCommentPreview.warm(_service, widget.sermon.id));
    }
    try {
      // Keep the sermon route and its video controller alive. No pause.
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black26,
        builder: (sheetContext) => AnimatedPadding(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: MediaQuery.viewInsetsOf(sheetContext).bottom > 0
                ? 0.94
                : 0.56,
            minChildSize: MediaQuery.viewInsetsOf(sheetContext).bottom > 0
                ? 0.70
                : 0.30,
            maxChildSize: 0.94,
            builder: (context, scrollController) => ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: MahubiriCommentsScreen(
                sermon: widget.sermon,
                scrollController: scrollController,
                accountService: _service,
                initialCount: _commentCount,
                onCountChanged: (count) {
                  if (mounted) setState(() => _liveCommentCount = count);
                },
              ),
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _commentsOpen = false);
        if (_likeSyncing) {
          _refreshAfterLike = true;
        } else if (!_busy) {
          unawaited(_load());
        }
      }
    }
  }

  Future<void> _share() async {
    if (_busy || _likeSyncing) return;
    setState(() => _busy = true);
    try {
      await widget.onNavigate();
      if (!mounted) return;
      if (!await requireMahubiriAccount(context, accountService: _service) ||
          !mounted) {
        return;
      }
      final sermon = widget.sermon;
      // Sharing must never expose a signed Cloudflare playback token or a
      // development localhost URL. A permanent deep link comes at deployment.
      final configured = const String.fromEnvironment('MAHUBIRI_SHARE_BASE');
      final uri = Uri.tryParse(configured);
      final link =
          uri != null &&
              uri.scheme == 'https' &&
              uri.host.isNotEmpty &&
              uri.userInfo.isEmpty &&
              !uri.hasQuery &&
              !uri.hasFragment
          ? '${configured.replaceFirst(RegExp(r'/+$'), '')}/${sermon.id}/'
          : null;
      final text = [
        sermon.title,
        if (sermon.episodeLabel.isNotEmpty) sermon.episodeLabel,
        if (sermon.scriptures.isNotEmpty) sermon.scriptures.join(' · '),
        'Tazama kwenye Mahubiri — Jifunze Biblia.',
        if (link != null) link,
      ].join('\n');
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imeshindikana kushiriki mahubiri.')),
        );
      }
    } finally {
      _finish();
    }
  }

  Widget _action(
    IconData icon,
    String label,
    String tooltip,
    VoidCallback? onPressed, {
    bool active = false,
    bool count = false,
    bool heart = false,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 52,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (heart)
                      ScaleTransition(
                        scale: _heartScale,
                        child: Icon(
                          icon,
                          color: active || widget.feed
                              ? mahubiriGold
                              : mahubiriBrown,
                          size: 24,
                        ),
                      )
                    else
                      Icon(
                        icon,
                        color: active || widget.feed
                            ? mahubiriGold
                            : mahubiriBrown,
                        size: 24,
                      ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        color: mahubiriBrown,
                        fontSize: 14,
                        fontWeight: count && widget.feed
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final likes = _likeCount;
    final comments = _commentCount;
    final openComments = _commentsOpen || !_commentsEnabled ? null : _comments;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 9),
        Row(
          children: [
            _action(
              _liked ? Icons.favorite : Icons.favorite_border,
              likes?.toString() ?? 'Penda',
              'Penda',
              _busy ? null : _like,
              active: _liked,
              count: likes != null,
              heart: true,
            ),
            _action(
              Icons.chat_bubble_outline,
              comments?.toString() ?? 'Maoni',
              'Maoni',
              openComments,
              count: comments != null,
            ),
            _action(
              Icons.shortcut_rounded,
              'Shiriki',
              'Shiriki',
              _busy || _likeSyncing ? null : _share,
            ),
            _action(
              _saved ? Icons.bookmark : Icons.bookmark_border,
              'Hifadhi',
              'Hifadhi',
              _busy || _likeSyncing ? null : () => _toggle('save'),
              active: _saved,
            ),
          ],
        ),
        if (_busy && (likes == null || comments == null))
          const LinearProgressIndicator(minHeight: 2, color: mahubiriGold),
        if (_error)
          TextButton(
            onPressed: _busy || _likeSyncing ? null : _load,
            child: const Text('Sasisha taarifa'),
          ),
        if (!widget.feed) const Divider(height: 24, color: Color(0xFFDCD2C5)),
        if (widget.belowActions != null)
          widget.belowActions!(comments, openComments),
      ],
    );
  }
}
