import 'package:flutter/material.dart';

import '../models/sermon.dart';
import '../services/mahubiri_account_service.dart';
import '../services/mahubiri_comment_preview.dart';
import 'mahubiri_account_form.dart';
import 'mahubiri_widgets.dart';

const _paper = Color(0xFFFAF9F6);
const _line = Color(0xFFE7DED2);

class MahubiriCommentsScreen extends StatefulWidget {
  const MahubiriCommentsScreen({
    super.key,
    required this.sermon,
    this.scrollController,
    this.accountService,
    this.initialCount,
    this.onCountChanged,
  });
  final Sermon sermon;
  final ScrollController? scrollController;
  final MahubiriAccountService? accountService;
  final int? initialCount;
  final ValueChanged<int>? onCountChanged;

  @override
  State<MahubiriCommentsScreen> createState() => _MahubiriCommentsScreenState();
}

class _MahubiriCommentsScreenState extends State<MahubiriCommentsScreen> {
  late final _service =
      widget.accountService ?? MahubiriAccountService.instance;
  late int? _count = widget.initialCount;
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _ownScroll = ScrollController();
  final List<Map<String, dynamic>> _items = [];
  final List<Map<String, dynamic>> _replies = [];
  Map<String, dynamic>? _replyTo;
  String? _openThread;
  int _replyPage = 0;
  int _replyGeneration = 0;
  bool _replyBusy = false;
  bool _replyMore = false;
  bool _supportsReplies = false;
  String? _replyError;
  bool _busy = true;
  bool _more = false;
  bool _sending = false;
  bool _deleting = false;
  int _page = 0;
  int _generation = 0;
  String? _error;
  String? _sendError;

  String get _path => '/api/v1/mahubiri/sermons/${widget.sermon.id}/comments/';
  ScrollController get _scroll => widget.scrollController ?? _ownScroll;
  bool get _sheet => widget.scrollController != null;

  @override
  void initState() {
    super.initState();
    // Public previews are only display data, never evidence of ownership.
    final preview = widget.sermon.commentsEnabled
        ? MahubiriCommentPreview.peek(_service, widget.sermon.id)
        : null;
    if (preview != null) {
      _items.addAll(
        (preview['results'] as List).map(
          (row) => Map<String, dynamic>.from(row as Map),
        ),
      );
      _more = preview['next'] is String;
      _supportsReplies = preview['comment_count'] is num;
      _count ??= (preview['comment_count'] as num?)?.toInt();
    }
    _load(reset: true);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _ownScroll.dispose();
    super.dispose();
  }

  void _setCount(int? value) {
    _count = value;
    if (value != null) widget.onCountChanged?.call(value);
  }

  Future<Map<String, dynamic>> _fetch(int page, {String? parentId}) async {
    final query = {
      'page': '$page',
      'threaded': '1',
      if (parentId != null) 'parent_id': parentId,
    };
    try {
      await _service.restore();
      if (_service.user != null) {
        return await _service.privateRequest('GET', _path, query: query);
      }
    } catch (_) {
      // Guests can still read publicly visible comments.
    }
    if (page == 1 && parentId == null && widget.sermon.commentCount != null) {
      return MahubiriCommentPreview.fetch(_service, widget.sermon.id);
    }
    return _service.publicRequest(_path, query: query);
  }

  Future<void> _load({bool reset = false}) async {
    if (_sending ||
        _deleting ||
        _replyBusy ||
        (!reset && (_busy || !_more)) ||
        (reset && _replyTo != null)) {
      return;
    }
    if (reset) {
      ++_replyGeneration;
      _openThread = null;
      _replyTo = null;
      _replyBusy = false;
      _replies.clear();
    }
    final generation = ++_generation;
    final target = reset ? 1 : _page + 1;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final json = await _fetch(target);
      final items = (json['results'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        if (reset) _items.clear();
        final ids = _items.map((c) => c['id']).toSet();
        _items.addAll(items.where((c) => ids.add(c['id'])));
        _page = target;
        _more = json['next'] is String;
        _supportsReplies = json.containsKey('comment_count');
        _setCount(
          (json['comment_count'] as num?)?.toInt() ??
              (json['count'] as num?)?.toInt() ??
              _count,
        );
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = e is AccountException
              ? e.message
              : 'Maoni hayakuweza kupakiwa.',
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  int _replyCount(Map<String, dynamic> comment) =>
      (comment['reply_count'] as num?)?.toInt() ?? 0;

  Future<void> _loadReplies(String id, {bool reset = true}) async {
    if (_sending || _deleting || (!reset && (_replyBusy || !_replyMore))) {
      return;
    }
    final generation = ++_replyGeneration;
    final page = reset ? 1 : _replyPage + 1;
    setState(() {
      if (reset) {
        _openThread = id;
        _replies.clear();
        _replyMore = false;
      }
      _replyBusy = true;
      _replyError = null;
    });
    try {
      final json = await _fetch(page, parentId: id);
      if (!mounted || generation != _replyGeneration) {
        return;
      }
      final rows = (json['results'] as List).map(
        (row) => Map<String, dynamic>.from(row as Map),
      );
      setState(() {
        final ids = _replies.map((row) => row['id']).toSet();
        _replies.addAll(rows.where((row) => ids.add(row['id'])));
        _replyPage = page;
        _replyMore = json['next'] is String;
        final rootIndex = _items.indexWhere((row) => row['id'] == id);
        if (rootIndex >= 0 && json['count'] is num) {
          _items[rootIndex]['reply_count'] = (json['count'] as num).toInt();
        }
        _setCount((json['comment_count'] as num?)?.toInt() ?? _count);
      });
    } catch (_) {
      if (mounted && generation == _replyGeneration) {
        setState(() => _replyError = 'Majibu hayakuweza kupakiwa.');
      }
    } finally {
      if (mounted && generation == _replyGeneration) {
        setState(() => _replyBusy = false);
      }
    }
  }

  void _selectReply(Map<String, dynamic> parent) {
    if (_sending || _deleting || _busy) {
      return;
    }
    setState(() => _replyTo = parent);
    if (_openThread != parent['id']) {
      _loadReplies(parent['id'] as String);
    }
    _focus.requestFocus();
  }

  void _toggleThread(Map<String, dynamic> parent) {
    if (_sending || _deleting || _busy) {
      return;
    }
    if (_openThread == parent['id']) {
      setState(() {
        ++_replyGeneration;
        _openThread = null;
        _replyBusy = false;
        _replies.clear();
        if (_replyTo == parent) _replyTo = null;
      });
    } else {
      if (_replyTo != parent) {
        setState(() => _replyTo = null);
      }
      _loadReplies(parent['id'] as String);
    }
  }

  Future<void> _post() async {
    final body = _text.text.trim();
    if (body.isEmpty ||
        body.length > 1000 ||
        _sending ||
        _deleting ||
        _busy ||
        _replyBusy) {
      return;
    }
    final parent = _replyTo;
    final parentId = parent?['id'];
    final target = parent == null ? _items : _replies;
    final oldReplyCount = parent == null ? 0 : _replyCount(parent);
    setState(() {
      _sending = true;
      _sendError = null;
    });
    final before = _count;
    final notifyCount = widget.onCountChanged;
    Map<String, dynamic>? optimistic;
    try {
      if (!await requireMahubiriAccount(context, accountService: _service)) {
        return;
      }
      if (!mounted) {
        return;
      }
      final user = _service.user;
      if (user == null) {
        return;
      }
      final local = <String, dynamic>{
        'id': 'local-${DateTime.now().microsecondsSinceEpoch}',
        'author': user.commentName,
        'is_official': user.isOfficial,
        'parent_id': parentId,
        'reply_count': 0,
        'body': body,
        'status': 'approved',
        'mine': true,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'local': true,
      };
      optimistic = local;
      setState(() {
        target.insert(0, local);
        if (parent != null) parent['reply_count'] = oldReplyCount + 1;
        _replyTo = null;
        _text.clear();
        _setCount(before == null ? null : before + 1);
      });
      if (parent == null && _scroll.hasClients) {
        _scroll.jumpTo(0);
      }
      MahubiriCommentPreview.invalidate(_service, widget.sermon.id);
      final result = await _service.privateRequest(
        'POST',
        _path,
        data: {'body': body, if (parentId != null) 'parent_id': parentId},
      );
      final approved = result['status'] == 'approved';
      final confirmedCount = approved
          ? (result['comment_count'] as num?)?.toInt() ??
                (before == null ? null : before + 1)
          : before;
      if (mounted) {
        setState(() {
          target.remove(local);
          if (approved) {
            target.insert(0, result);
          } else {
            if (parent != null) {
              parent['reply_count'] = oldReplyCount;
              _replyTo = parent;
            }
            _text.text = body;
          }
          _setCount(confirmedCount);
          if (!approved) {
            _sendError = 'Seva bado haijasasishwa kwa maoni ya papo hapo.';
          }
        });
      } else if (confirmedCount != null) {
        notifyCount?.call(confirmedCount);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          if (optimistic != null) {
            target.remove(optimistic);
            if (parent != null) {
              parent['reply_count'] = oldReplyCount;
              _replyTo = parent;
            }
            _setCount(before);
            if (_text.text.isEmpty) {
              _text.text = body;
            }
          }
          _sendError = e is AccountException
              ? e.message
              : 'Maoni hayakutumwa. Jaribu tena.';
        });
      } else if (optimistic != null && before != null) {
        notifyCount?.call(before);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> comment) async {
    if (_sending ||
        _deleting ||
        _busy ||
        _replyBusy ||
        comment['local'] == true) {
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Futa maoni yako?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ghairi'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Futa'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirm != true ||
        _sending ||
        _deleting ||
        _busy ||
        _replyBusy) {
      return;
    }
    final before = _count;
    final isReply = comment['parent_id'] != null;
    final target = isReply ? _replies : _items;
    final index = target.indexOf(comment);
    if (index < 0) {
      return;
    }
    final parentIndex = isReply
        ? _items.indexWhere((row) => row['id'] == comment['parent_id'])
        : -1;
    final parent = parentIndex >= 0 ? _items[parentIndex] : null;
    final oldReplyCount = parent == null ? 0 : _replyCount(parent);
    final removedCount = isReply ? 1 : 1 + _replyCount(comment);
    final notifyCount = widget.onCountChanged;
    setState(() {
      _deleting = true;
      _sendError = null;
      target.removeAt(index);
      if (parent != null) {
        parent['reply_count'] = oldReplyCount > 0 ? oldReplyCount - 1 : 0;
      }
      if (!isReply) _replyTo = null;
      _setCount(
        before == null
            ? null
            : (before >= removedCount ? before - removedCount : 0),
      );
    });
    var deleted = false;
    try {
      MahubiriCommentPreview.invalidate(_service, widget.sermon.id);
      await _service.privateRequest('DELETE', '$_path${comment['id']}/');
      deleted = true;
    } catch (e) {
      if (mounted) {
        setState(() {
          target.insert(
            index <= target.length ? index : target.length,
            comment,
          );
          if (parent != null) parent['reply_count'] = oldReplyCount;
          _setCount(before);
          _sendError = e is AccountException
              ? e.message
              : 'Maoni hayakuweza kufutwa.';
        });
      } else if (before != null) {
        notifyCount?.call(before);
      }
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
        // Reset offset pagination after deleting an item so no later comment
        // is skipped. Keep the optimistic list visible during refresh.
        if (deleted) {
          if (isReply && parent != null) {
            await _loadReplies(parent['id'] as String);
          } else {
            await _load(reset: true);
          }
        }
      }
    }
  }

  Widget _header() => Column(
    children: [
      if (_sheet)
        Container(
          width: 38,
          height: 4,
          margin: const EdgeInsets.only(top: 10, bottom: 3),
          decoration: BoxDecoration(
            color: mahubiriMuted.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: SizedBox(
          height: 51,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Maoni',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: mahubiriBrown,
                      letterSpacing: -0.4,
                    ),
                  ),
                  if (_count != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4E9CF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$_count',
                        style: const TextStyle(
                          color: mahubiriBrown,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Align(
                alignment: _sheet
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: IconButton(
                  tooltip: _sheet ? 'Funga maoni' : 'Rudi',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    _sheet ? Icons.close_rounded : Icons.arrow_back,
                    color: mahubiriBrown,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const Divider(height: 1, color: _line),
    ],
  );

  Widget _empty() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 28),
    child: Column(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: Color(0xFFF5ECD9),
          child: Icon(
            Icons.chat_bubble_outline_rounded,
            color: mahubiriGold,
            size: 28,
          ),
        ),
        SizedBox(height: 13),
        Text(
          'Bado hakuna maoni.',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: mahubiriBrown,
          ),
        ),
        SizedBox(height: 2),
        Text(
          'Kuwa wa kwanza kushiriki mawazo yako.',
          textAlign: TextAlign.center,
          style: TextStyle(color: mahubiriMuted, fontSize: 13),
        ),
      ],
    ),
  );

  Widget _thread(Map<String, dynamic> comment) {
    final open = _openThread == comment['id'];
    final count = _replyCount(comment);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _comment(comment),
        if (_supportsReplies && (count > 0 || open))
          Padding(
            padding: const EdgeInsets.only(left: 70),
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 30),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                alignment: Alignment.centerLeft,
              ),
              onPressed: _sending || _deleting
                  ? null
                  : () => _toggleThread(comment),
              child: Text(
                open ? 'Ficha majibu' : 'Ona majibu ($count)',
                style: const TextStyle(
                  color: mahubiriGold,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (open) ...[
          for (final reply in _replies) _comment(reply, isReply: true),
          if (_replyBusy)
            const Padding(
              padding: EdgeInsets.only(left: 80, bottom: 12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          if (_replyError != null)
            Padding(
              padding: const EdgeInsets.only(left: 70),
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 30),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                ),
                onPressed: () => _loadReplies(comment['id'] as String),
                child: Text('$_replyError Jaribu tena.'),
              ),
            ),
          if (_replyMore && !_replyBusy)
            Padding(
              padding: const EdgeInsets.only(left: 70),
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 30),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  alignment: Alignment.centerLeft,
                ),
                onPressed: () =>
                    _loadReplies(comment['id'] as String, reset: false),
                child: const Text('Ona majibu zaidi'),
              ),
            ),
        ],
      ],
    );
  }

  Widget _comment(Map<String, dynamic> comment, {bool isReply = false}) {
    final name = comment['author'] as String? ?? '';
    final local = comment['local'] == true;
    final official = comment['is_official'] == true;
    return Padding(
      key: ValueKey(comment['id']),
      padding: EdgeInsets.fromLTRB(isReply ? 62 : 16, isReply ? 3 : 6, 10, 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CommentAvatar(
            name: name,
            mine: comment['mine'] == true,
            official: official,
            radius: isReply ? 17 : 21,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: mahubiriBrown,
                      ),
                    ),
                    if (official)
                      const Tooltip(
                        message: 'Akaunti rasmi ya Jifunze Biblia',
                        child: Icon(
                          Icons.verified,
                          key: ValueKey('official-badge'),
                          size: 17,
                          color: Color(0xFF1684DA),
                        ),
                      ),
                    Text(
                      local ? 'Inatumwa…' : _commentAge(comment['created_at']),
                      style: const TextStyle(
                        color: mahubiriMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  comment['body'] as String? ?? '',
                  style: const TextStyle(
                    color: mahubiriBrown,
                    fontSize: 14.5,
                    height: 1.25,
                  ),
                ),
                if (!local &&
                    !isReply &&
                    _supportsReplies &&
                    widget.sermon.commentsEnabled)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: mahubiriMuted,
                      minimumSize: const Size(44, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.centerLeft,
                    ),
                    onPressed: _sending || _deleting || _busy
                        ? null
                        : () => _selectReply(comment),
                    child: const Text(
                      'Jibu',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (comment['mine'] == true && !local)
            PopupMenuButton<String>(
              tooltip: 'Chaguo za maoni',
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.more_horiz_rounded,
                color: mahubiriMuted,
                size: 21,
              ),
              onSelected: (_) => _delete(comment),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('Futa maoni')),
              ],
            ),
        ],
      ),
    );
  }

  Widget _composer() => DecoratedBox(
    decoration: const BoxDecoration(
      color: _paper,
      border: Border(top: BorderSide(color: _line)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyTo != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Unamjibu ${_replyTo!['author']}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: mahubiriMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Ghairi jibu',
                  onPressed: _sending
                      ? null
                      : () => setState(() => _replyTo = null),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: mahubiriMuted,
                  ),
                ),
              ],
            ),
          if (_sendError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(
                _sendError!,
                style: const TextStyle(color: Color(0xFF9C392C), fontSize: 12),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: _CommentAvatar(
                  name: _service.user?.commentName ?? '',
                  mine: true,
                  official: _service.user?.isOfficial == true,
                  radius: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: _line),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _text,
                          focusNode: _focus,
                          enabled: !_sending,
                          minLines: 1,
                          maxLines: _sheet ? 2 : 4,
                          maxLength: 1000,
                          textCapitalization: TextCapitalization.sentences,
                          style: const TextStyle(
                            color: mahubiriBrown,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: _replyTo == null
                                ? 'Andika maoni yako…'
                                : 'Andika jibu lako…',
                            hintStyle: const TextStyle(
                              color: mahubiriMuted,
                              fontSize: 13,
                            ),
                            counterText: '',
                            isDense: true,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.fromLTRB(
                              14,
                              13,
                              4,
                              13,
                            ),
                          ),
                        ),
                      ),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _text,
                        builder: (context, value, _) {
                          final enabled =
                              value.text.trim().isNotEmpty &&
                              !_sending &&
                              !_deleting &&
                              !_busy &&
                              !_replyBusy;
                          return Padding(
                            padding: const EdgeInsets.all(4),
                            child: IconButton(
                              tooltip: 'Tuma maoni',
                              onPressed: enabled ? _post : null,
                              style: IconButton.styleFrom(
                                backgroundColor: mahubiriGold,
                                disabledBackgroundColor: const Color(
                                  0xFFF0EAE0,
                                ),
                                foregroundColor: Colors.white,
                                disabledForegroundColor: mahubiriMuted,
                                minimumSize: const Size(38, 38),
                                padding: EdgeInsets.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(
                                Icons.arrow_upward_rounded,
                                size: 20,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _paper,
    resizeToAvoidBottomInset: !_sheet,
    body: SafeArea(
      top: !_sheet,
      child: Column(
        children: [
          _header(),
          Expanded(
            child: RefreshIndicator(
              color: mahubiriGold,
              onRefresh: () => _load(reset: true),
              child: ListView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 6),
                children: [
                  if (_busy && _items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: mahubiriGold,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  if (_error != null)
                    MahubiriMessage(
                      message: _error!,
                      onRetry: () => _load(reset: true),
                    ),
                  if (!_busy && _error == null && _items.isEmpty) _empty(),
                  for (final comment in _items) _thread(comment),
                  if (_more)
                    Center(
                      child: TextButton(
                        onPressed: _busy || _sending || _deleting || _replyBusy
                            ? null
                            : () => _load(),
                        child: const Text(
                          'Ona maoni zaidi',
                          style: TextStyle(color: mahubiriGold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (widget.sermon.commentsEnabled) _composer(),
        ],
      ),
    ),
  );
}

String _commentAge(dynamic raw) {
  final date = raw is String ? DateTime.tryParse(raw) : null;
  if (date == null) return '';
  final elapsed = DateTime.now().difference(date);
  if (elapsed.inMinutes < 1) return 'Sasa hivi';
  if (elapsed.inHours < 1) return 'Dakika ${elapsed.inMinutes}';
  if (elapsed.inDays < 1) return 'Saa ${elapsed.inHours}';
  if (elapsed.inDays < 7) return 'Siku ${elapsed.inDays}';
  if (elapsed.inDays < 30) return 'Wiki ${elapsed.inDays ~/ 7}';
  final local = date.toLocal();
  return '${local.day}/${local.month}/${local.year}';
}

class _CommentAvatar extends StatelessWidget {
  const _CommentAvatar({
    required this.name,
    this.mine = false,
    this.official = false,
    this.radius = 21,
  });
  final String name;
  final bool mine;
  final bool official;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final initials = words
        .take(2)
        .map((word) => String.fromCharCode(word.runes.first))
        .join()
        .toUpperCase();
    const palettes = [
      [Color(0xFFE9D4AD), Color(0xFF77501E)],
      [Color(0xFFEADBD6), Color(0xFF76463A)],
      [Color(0xFFDDE3CE), Color(0xFF52613B)],
      [Color(0xFFE6DCE9), Color(0xFF70517E)],
    ];
    final index =
        name.runes.fold<int>(0, (sum, rune) => sum + rune) % palettes.length;
    final palette = palettes[index];
    if (official) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: mahubiriGold,
        foregroundColor: Colors.white,
        foregroundImage: const AssetImage(
          'assets/images/jifunze_official_avatar.png',
        ),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: mine ? const Color(0xFFF4E9CF) : palette[0],
      foregroundColor: mine ? mahubiriBrown : palette[1],
      child: initials.isEmpty
          ? Icon(Icons.person_outline_rounded, size: radius)
          : Text(
              initials,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: radius * 0.64,
              ),
            ),
    );
  }
}
