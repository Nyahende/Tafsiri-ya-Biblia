import 'package:flutter/material.dart';

import '../models/mahubiri_account.dart';
import '../models/sermon.dart';
import '../services/bookmark_service.dart';
import '../services/mahubiri_account_service.dart';
import '../services/mahubiri_api.dart';
import 'mahubiri_account_form.dart';
import 'mahubiri_widgets.dart';
import 'saved_verses_screen.dart';
import 'sermon_detail_screen.dart';
import 'verse_reading_screen.dart';

const _paper = Color(0xFFFAF9F6);
const _card = Color(0xFFFFFDF8);
const _line = Color(0xFFE1D5BF);
const _goldInk = Color(0xFF946D00);
const _red = Color(0xFFB3261E);

enum _ProfileTab { verses, saved, liked }

class MahubiriProfileScreen extends StatefulWidget {
  const MahubiriProfileScreen({super.key});

  @override
  State<MahubiriProfileScreen> createState() => _MahubiriProfileScreenState();
}

class _MahubiriProfileScreenState extends State<MahubiriProfileScreen> {
  final _service = MahubiriAccountService.instance;
  _ProfileTab _tab = _ProfileTab.verses;
  bool _loading = true;
  String? _error;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore({bool refreshContent = false}) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _service.restore();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is AccountException
              ? e.message
              : 'Akaunti haikuweza kupakiwa.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          if (refreshContent) _revision++;
        });
      }
    }
  }

  Future<void> _open(AccountMode mode) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => MahubiriAccountForm(mode: mode)),
    );
    if (mounted) await _restore(refreshContent: true);
  }

  Future<void> _logout() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final revoked = await _service.logout();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              revoked
                  ? 'Umeondoka kwenye akaunti.'
                  : 'Umeondoka kwenye simu. Seva haikuthibitisha kuondoka.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is AccountException
              ? e.message
              : 'Imeshindikana kuondoka.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _revision++;
        });
      }
    }
  }

  Future<void> _settings() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _paper,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'Mipangilio',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: mahubiriBrown,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_outline, color: mahubiriBrown),
              title: const Text('Dhibiti mistari iliyohifadhiwa'),
              onTap: () => Navigator.pop(sheetContext, 'verses'),
            ),
            if (_service.user != null) ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: mahubiriBrown),
                title: const Text('Hariri wasifu'),
                onTap: () => Navigator.pop(sheetContext, 'edit'),
              ),
              ListTile(
                leading: const Icon(Icons.lock_outline, color: mahubiriBrown),
                title: const Text('Badili nenosiri'),
                onTap: () => Navigator.pop(sheetContext, 'password'),
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: mahubiriBrown),
                title: const Text('Ondoka'),
                onTap: () => Navigator.pop(sheetContext, 'logout'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: _red),
                title: const Text(
                  'Futa akaunti',
                  style: TextStyle(color: _red),
                ),
                onTap: () => Navigator.pop(sheetContext, 'delete'),
              ),
            ] else ...[
              ListTile(
                leading: const Icon(Icons.login, color: mahubiriBrown),
                title: const Text('Ingia'),
                onTap: () => Navigator.pop(sheetContext, 'login'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.person_add_outlined,
                  color: mahubiriBrown,
                ),
                title: const Text('Fungua akaunti'),
                onTap: () => Navigator.pop(sheetContext, 'register'),
              ),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'verses':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SavedVersesScreen()),
        );
        if (mounted) setState(() => _revision++);
      case 'edit':
        await _open(AccountMode.edit);
      case 'password':
        await _open(AccountMode.change);
      case 'logout':
        await _logout();
      case 'delete':
        await _open(AccountMode.delete);
      case 'login':
        await _open(AccountMode.login);
      case 'register':
        await _open(AccountMode.register);
    }
  }

  Widget _header(MahubiriAccount? user) {
    final signedIn = user != null;
    final parts =
        user?.fullName
            .trim()
            .split(RegExp(r'\s+'))
            .where((part) => part.isNotEmpty)
            .toList() ??
        <String>[];
    final initials = parts.isEmpty
        ? '?'
        : parts.length == 1
        ? parts.first.characters.first.toUpperCase()
        : (parts.first.characters.first + parts.last.characters.first)
              .toUpperCase();
    return Padding(
      padding: const EdgeInsets.fromLTRB(17, 24, 17, 23),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 91,
                height: 91,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: mahubiriGold.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: CircleAvatar(
                  backgroundColor: const Color(0xFFB68605),
                  child: signedIn
                      ? Padding(
                          padding: const EdgeInsets.all(8),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 31,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.person_outline_rounded,
                          color: Colors.white,
                          size: 39,
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.fullName ?? 'Karibu Jifunze Biblia',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: mahubiriBrown,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user?.email ?? 'Ingia ili kushiriki Mahubiri.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: mahubiriBrown,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _loading
                          ? null
                          : () => _open(
                              signedIn ? AccountMode.edit : AccountMode.login,
                            ),
                      icon: Icon(
                        signedIn ? Icons.edit_outlined : Icons.login_rounded,
                        color: _goldInk,
                        size: 17,
                      ),
                      label: Text(signedIn ? 'Hariri wasifu' : 'Ingia'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: mahubiriBrown,
                        side: const BorderSide(color: mahubiriGold, width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        minimumSize: const Size(0, 40),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (!signedIn)
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () => _open(AccountMode.register),
                        style: TextButton.styleFrom(foregroundColor: _goldInk),
                        child: const Text('Fungua akaunti'),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(minHeight: 2, color: mahubiriGold),
            ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: _red)),
            TextButton(onPressed: _restore, child: const Text('Jaribu tena')),
          ],
        ],
      ),
    );
  }

  Widget _tabs() {
    const labels = ['Mistari', 'Mahubiri', 'Pendwa'];
    const icons = [
      Icons.menu_book_outlined,
      Icons.bookmark_border_rounded,
      Icons.favorite_border_rounded,
    ];
    final scaledLabel = MediaQuery.textScalerOf(context).scale(13);
    final labelHeight = scaledLabel * (scaledLabel > 16 ? 2.1 : 1.45);
    return Material(
      color: _card,
      elevation: 0,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < _ProfileTab.values.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: _tab.index == i,
                child: InkWell(
                  onTap: () {
                    if (_tab.index != i) {
                      setState(() => _tab = _ProfileTab.values[i]);
                    }
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(3, 13, 3, 12),
                        child: Column(
                          children: [
                            Icon(
                              icons[i],
                              size: 26,
                              color: _tab.index == i ? _goldInk : mahubiriBrown,
                            ),
                            const SizedBox(height: 5),
                            SizedBox(
                              height: labelHeight.clamp(20.0, 70.0).toDouble(),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: Text(
                                  labels[i],
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: _tab.index == i
                                        ? _goldInk
                                        : mahubiriBrown,
                                    fontWeight: _tab.index == i
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 4,
                          decoration: BoxDecoration(
                            color: _tab.index == i
                                ? mahubiriGold
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _content(MahubiriAccount? user) {
    switch (_tab) {
      case _ProfileTab.verses:
        return _ProfileVerses(key: ValueKey('verses-$_revision'));
      case _ProfileTab.saved:
      case _ProfileTab.liked:
        final liked = _tab == _ProfileTab.liked;
        if (user == null) {
          return Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                _heading(
                  liked ? 'Mahubiri ninayopenda' : 'Mahubiri niliyohifadhi',
                ),
                const SizedBox(height: 22),
                Icon(
                  liked ? Icons.favorite_border : Icons.bookmark_border,
                  size: 42,
                  color: _goldInk,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Ingia kwenye akaunti yako ili kuona mahubiri yako.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mahubiriMuted),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loading ? null : () => _open(AccountMode.login),
                  style: FilledButton.styleFrom(backgroundColor: mahubiriBrown),
                  child: const Text('Ingia'),
                ),
              ],
            ),
          );
        }
        return _ProfileSermons(
          key: ValueKey('${user.id}-${_tab.index}-$_revision'),
          accountId: user.id,
          liked: liked,
        );
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _service,
    builder: (context, _) {
      final user = _service.user;
      return Scaffold(
        backgroundColor: _paper,
        appBar: AppBar(
          backgroundColor: _paper,
          foregroundColor: mahubiriBrown,
          elevation: 1,
          shadowColor: Colors.black26,
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
          titleSpacing: 0,
          title: const Row(
            children: [
              SizedBox(
                height: 27,
                child: VerticalDivider(color: _line, thickness: 1, width: 9),
              ),
              SizedBox(width: 9),
              Flexible(
                child: Text(
                  'Wasifu wangu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: mahubiriBrown,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Mipangilio',
              icon: const Icon(
                Icons.settings_outlined,
                color: _goldInk,
                size: 27,
              ),
              onPressed: _loading ? null : _settings,
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            color: mahubiriGold,
            onRefresh: () => _restore(refreshContent: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [_header(user), _tabs(), _content(user)],
            ),
          ),
        ),
      );
    },
  );
}

Widget _heading(String title) => Text(
  title,
  style: const TextStyle(
    color: mahubiriBrown,
    fontSize: 21,
    fontWeight: FontWeight.w700,
  ),
);

Widget _empty(String message, IconData icon) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
  child: Column(
    children: [
      Icon(icon, color: _goldInk, size: 40),
      const SizedBox(height: 10),
      Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: mahubiriMuted),
      ),
    ],
  ),
);

class _ProfileVerses extends StatefulWidget {
  const _ProfileVerses({super.key});
  @override
  State<_ProfileVerses> createState() => _ProfileVersesState();
}

class _ProfileVersesState extends State<_ProfileVerses> {
  List<BibleBookmark> _bookmarks = [];
  bool _loading = true;
  bool _searching = false;
  String _query = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bookmarks = await BookmarkService.getBookmarks();
      if (mounted) setState(() => _bookmarks = bookmarks);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Imeshindikana kupakia mistari iliyohifadhiwa.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(BibleBookmark bookmark) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerseReadingScreen(
          bookName: bookmark.bookName,
          chapterNumber: bookmark.chapterNumber,
          chapterCount: bookmark.chapterCount,
          initialVerseNumber: bookmark.verseNumber,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _remove(BibleBookmark bookmark) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ondoa mstari?'),
        content: Text(bookmark.reference),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Ghairi'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ondoa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await BookmarkService.removeBookmark(
        bookName: bookmark.bookName,
        chapterNumber: bookmark.chapterNumber,
        verseNumber: bookmark.verseNumber,
      );
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imeshindikana kuondoa mstari.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final results = _bookmarks
        .where(
          (bookmark) => '${bookmark.reference} ${bookmark.verseText}'
              .toLowerCase()
              .contains(query),
        )
        .toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 21, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: Row(
              children: [
                Expanded(child: _heading('Mistari niliyohifadhi')),
                IconButton(
                  tooltip: _searching ? 'Funga utafutaji' : 'Tafuta mistari',
                  icon: Icon(
                    _searching ? Icons.close : Icons.search_rounded,
                    color: _goldInk,
                    size: 27,
                  ),
                  onPressed: () => setState(() {
                    _searching = !_searching;
                    if (!_searching) _query = '';
                  }),
                ),
              ],
            ),
          ),
          if (_searching)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Tafuta andiko au maneno',
                  prefixIcon: const Icon(Icons.search, color: _goldInk),
                  filled: true,
                  fillColor: _card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 6),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: mahubiriGold),
              ),
            )
          else if (_error != null)
            MahubiriMessage(message: _error!, onRetry: _load)
          else if (results.isEmpty)
            _empty(
              query.isNotEmpty
                  ? 'Hakuna mistari inayolingana na utafutaji.'
                  : 'Bado hujahifadhi mistari. Gusa mstari unaposoma Biblia, kisha uchague Hifadhi.',
              Icons.bookmark_border_rounded,
            )
          else
            for (final bookmark in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: _card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: _line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _open(bookmark),
                    onLongPress: () => _remove(bookmark),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(15, 15, 12, 15),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.only(
                              right: 14,
                              top: 4,
                              bottom: 16,
                            ),
                            decoration: const BoxDecoration(
                              border: Border(right: BorderSide(color: _line)),
                            ),
                            child: const Icon(
                              Icons.bookmark_rounded,
                              color: mahubiriGold,
                              size: 25,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bookmark.reference,
                                  style: const TextStyle(
                                    color: mahubiriBrown,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  bookmark.verseText,
                                  style: const TextStyle(
                                    color: mahubiriBrown,
                                    fontSize: 15,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: mahubiriBrown,
                            size: 25,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// PRIVATE collection, keyed by both account and tab so data from a previous
/// signed-in account is never reused in a new account's profile.
class _ProfileSermons extends StatefulWidget {
  const _ProfileSermons({
    super.key,
    required this.accountId,
    required this.liked,
  });
  final int accountId;
  final bool liked;
  @override
  State<_ProfileSermons> createState() => _ProfileSermonsState();
}

class _ProfileSermonsState extends State<_ProfileSermons> {
  final _service = MahubiriAccountService.instance;
  final _api = MahubiriApi();
  final _items = <Sermon>[];
  bool _busy = true;
  bool _more = false;
  int _page = 0;
  int _generation = 0;
  String? _error;

  bool get _sameAccount => _service.user?.id == widget.accountId;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (!mounted || !_sameAccount || (!reset && (_busy || !_more))) return;
    final generation = ++_generation;
    final page = reset ? 1 : _page + 1;
    setState(() {
      _busy = true;
      _error = null;
      if (reset) {
        _items.clear();
        _page = 0;
        _more = false;
      }
    });
    try {
      final data = await _service.privateRequest(
        'GET',
        widget.liked ? '/api/v1/mahubiri/liked/' : '/api/v1/mahubiri/saved/',
        query: {'page': '$page'},
      );
      final result = SermonPage.fromJson(data);
      if (!mounted || generation != _generation || !_sameAccount) return;
      setState(() {
        final ids = _items.map((item) => item.id).toSet();
        _items.addAll(result.items.where((item) => ids.add(item.id)));
        _page = page;
        _more = result.hasMore;
      });
    } catch (e) {
      if (mounted && generation == _generation && _sameAccount) {
        setState(
          () => _error = e is AccountException
              ? e.message
              : 'Mahubiri hayakupatikana.',
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  Future<void> _open(Sermon sermon) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SermonDetailScreen(sermonId: sermon.id, api: _api),
      ),
    );
    if (mounted && _sameAccount) await _load(reset: true);
  }

  Future<void> _remove(Sermon sermon) async {
    if (_busy || !_sameAccount) return;
    setState(() => _busy = true);
    try {
      await _service.privateRequest(
        'DELETE',
        '/api/v1/mahubiri/sermons/${sermon.id}/${widget.liked ? 'like' : 'save'}/',
      );
      if (mounted && _sameAccount) await _load(reset: true);
    } catch (e) {
      if (mounted && _sameAccount) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is AccountException
                  ? e.message
                  : 'Imeshindikana kuondoa mahubiri.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 22, 14, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(
          widget.liked ? 'Mahubiri ninayopenda' : 'Mahubiri niliyohifadhi',
        ),
        const SizedBox(height: 16),
        if (_busy && _items.isEmpty)
          const Center(child: CircularProgressIndicator(color: mahubiriGold)),
        if (_error != null)
          MahubiriMessage(message: _error!, onRetry: () => _load(reset: true)),
        if (!_busy && _error == null && _items.isEmpty)
          _empty(
            widget.liked
                ? 'Bado hujapenda mahubiri.'
                : 'Bado hujahifadhi mahubiri.',
            widget.liked
                ? Icons.favorite_border_rounded
                : Icons.bookmark_border_rounded,
          ),
        for (final sermon in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: _card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: _line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _open(sermon),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 106,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SermonCover(
                            sermon: sermon,
                            api: _api,
                            showDuration: false,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sermon.title,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: mahubiriBrown,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              sermon.episodeLabel.isNotEmpty
                                  ? sermon.episodeLabel
                                  : sermon.durationLabel,
                              style: const TextStyle(
                                color: mahubiriMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: widget.liked
                            ? 'Ondoa pendwa'
                            : 'Ondoa kwenye yaliyohifadhiwa',
                        icon: Icon(
                          widget.liked
                              ? Icons.favorite_rounded
                              : Icons.bookmark_rounded,
                          color: _goldInk,
                        ),
                        onPressed: _busy ? null : () => _remove(sermon),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (_more)
          Center(
            child: OutlinedButton(
              onPressed: _busy ? null : () => _load(),
              child: Text(_busy ? 'Inapakia…' : 'Pakia zaidi'),
            ),
          ),
      ],
    ),
  );
}
