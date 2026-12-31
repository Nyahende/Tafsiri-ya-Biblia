/// Owns exactly one prepared resource until the caller takes it.
/// Cancellation invalidates both ready and in-flight resources, which are
/// released instead of being handed to a screen that is no longer visible.
class MahubiriPlaybackWarmup<T extends Object> {
  MahubiriPlaybackWarmup({required this.create, required this.release});

  final Future<T> Function(bool Function() isCurrent) create;
  final Future<void> Function(T resource) release;

  Future<T>? _pending;
  T? _ready;
  int _generation = 0;

  T? get ready => _ready;

  Future<T> prepare() {
    final ready = _ready;
    if (ready != null) {
      return Future.value(ready);
    }
    final pending = _pending;
    if (pending != null) {
      return pending;
    }
    final generation = ++_generation;
    final future = _build(generation);
    _pending = future;
    return future;
  }

  Future<T> _build(int generation) async {
    bool current() => _generation == generation;
    try {
      // Yield first so _pending is assigned even if create fails immediately.
      await Future<void>.value();
      if (!current()) {
        throw const MahubiriPreparationCancelled();
      }
      final result = await create(current);
      if (!current()) {
        await release(result);
        throw const MahubiriPreparationCancelled();
      }
      _ready = result;
      return result;
    } finally {
      if (current()) {
        _pending = null;
      }
    }
  }

  /// Transfers ownership to the active player, never to two callers.
  bool take(T resource) {
    if (!identical(_ready, resource)) {
      return false;
    }
    _ready = null;
    return true;
  }

  Future<void> discard() async {
    ++_generation;
    _pending = null;
    final ready = _ready;
    _ready = null;
    if (ready != null) {
      await release(ready);
    }
  }
}

class MahubiriPreparationCancelled implements Exception {
  const MahubiriPreparationCancelled();
}
