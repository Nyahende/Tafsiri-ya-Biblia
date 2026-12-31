import 'package:flutter/material.dart';

import '../models/sermon.dart';
import '../services/mahubiri_account_service.dart';
import '../services/mahubiri_api.dart';
import 'mahubiri_widgets.dart';
import 'sermon_detail_screen.dart';

class MahubiriSavedScreen extends StatefulWidget {
  const MahubiriSavedScreen({super.key});

  @override
  State<MahubiriSavedScreen> createState() => _MahubiriSavedScreenState();
}

class _MahubiriSavedScreenState extends State<MahubiriSavedScreen> {
  final _service = MahubiriAccountService.instance;
  final _api = MahubiriApi();
  List<Sermon> _items = [];
  bool _busy = true;
  bool _more = false;
  int _page = 0;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (!reset && (_busy || !_more)) return;
    final generation = ++_generation;
    final target = reset ? 1 : _page + 1;
    setState(() {
      _busy = true;
      _error = null;
      if (reset) {
        _items = [];
        _more = false;
        _page = 0;
      }
    });
    try {
      final json = await _service.privateRequest(
        'GET',
        '/api/v1/mahubiri/saved/',
        query: {'page': '$target'},
      );
      final result = SermonPage.fromJson(json);
      if (!mounted || generation != _generation) return;
      setState(() {
        final ids = _items.map((s) => s.id).toSet();
        _items.addAll(result.items.where((s) => ids.add(s.id)));
        _page = target;
        _more = result.hasMore;
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = e is AccountException
              ? e.message
              : 'Mahubiri yaliyohifadhiwa hayakupatikana.',
        );
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mahubiri yaliyohifadhiwa'),
      foregroundColor: mahubiriBrown,
      backgroundColor: const Color(0xFFFAF9F6),
    ),
    body: RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy && _items.isEmpty)
            const Center(child: CircularProgressIndicator()),
          if (_error != null)
            MahubiriMessage(
              message: _error!,
              onRetry: () => _load(reset: true),
            ),
          if (!_busy && _error == null && _items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Bado hujahifadhi mahubiri.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final item in _items)
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  InkWell(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              SermonDetailScreen(sermonId: item.id, api: _api),
                        ),
                      );
                      if (mounted) await _load(reset: true);
                    },
                    child: SermonCover(sermon: item, api: _api),
                  ),
                  ListTile(
                    title: Text(item.title),
                    subtitle: Text(item.episodeLabel),
                    trailing: IconButton(
                      tooltip: 'Ondoa kwenye yaliyohifadhiwa',
                      icon: const Icon(Icons.bookmark_remove_outlined),
                      onPressed: _busy
                          ? null
                          : () async {
                              setState(() => _busy = true);
                              try {
                                await _service.privateRequest(
                                  'DELETE',
                                  '/api/v1/mahubiri/sermons/${item.id}/save/',
                                );
                                if (mounted) await _load(reset: true);
                              } catch (e) {
                                if (context.mounted) {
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
                            },
                    ),
                  ),
                ],
              ),
            ),
          if (_more)
            Center(
              child: OutlinedButton(
                onPressed: _busy ? null : _load,
                child: Text(_busy ? 'Inapakia…' : 'Pakia zaidi'),
              ),
            ),
        ],
      ),
    ),
  );
}
