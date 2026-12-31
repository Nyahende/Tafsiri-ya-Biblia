import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:jifunzebiblia/services/mahubiri_playback_warmup.dart';

class _Resource {}

void main() {
  test('preparation and Play share a single request and player', () async {
    final result = Completer<_Resource>();
    var creations = 0;
    final released = <_Resource>[];
    final warmup = MahubiriPlaybackWarmup<_Resource>(
      create: (_) {
        creations++;
        return result.future;
      },
      release: (value) async {
        released.add(value);
      },
    );

    final prefetch = warmup.prepare();
    final tap = warmup.prepare();
    expect(identical(prefetch, tap), isTrue);
    final resource = _Resource();
    result.complete(resource);
    expect(await tap, same(resource));
    expect(await prefetch, same(resource));
    expect(await warmup.prepare(), same(resource));
    expect(creations, 1);
    expect(warmup.take(resource), isTrue);
    expect(warmup.take(resource), isFalse);
    await warmup.discard();
    expect(released, isEmpty);
  });

  test('leaving before initialization releases stale completion', () async {
    final result = Completer<_Resource>();
    final started = Completer<void>();
    final released = <_Resource>[];
    final warmup = MahubiriPlaybackWarmup<_Resource>(
      create: (_) {
        started.complete();
        return result.future;
      },
      release: (value) async {
        released.add(value);
      },
    );
    final pending = warmup.prepare();
    final cancelled = expectLater(
      pending,
      throwsA(isA<MahubiriPreparationCancelled>()),
    );
    await started.future;
    await warmup.discard();
    final resource = _Resource();
    result.complete(resource);
    await cancelled;
    expect(warmup.ready, isNull);
    expect(released, [resource]);
  });

  test(
    'expired ready resource is released and next tap prepares again',
    () async {
      final released = <_Resource>[];
      final warmup = MahubiriPlaybackWarmup<_Resource>(
        create: (_) async => _Resource(),
        release: (value) async {
          released.add(value);
        },
      );
      final first = await warmup.prepare();
      await warmup.discard();
      expect(released, [first]);
      final second = await warmup.prepare();
      expect(second, isNot(same(first)));
      expect(warmup.take(second), isTrue);
    },
  );

  test('failed preparation can be retried', () async {
    var attempts = 0;
    final resource = _Resource();
    final warmup = MahubiriPlaybackWarmup<_Resource>(
      create: (_) async {
        if (++attempts == 1) {
          throw StateError('Network failed');
        }
        return resource;
      },
      release: (_) async {},
    );
    await expectLater(warmup.prepare(), throwsStateError);
    expect(await warmup.prepare(), same(resource));
    expect(warmup.take(resource), isTrue);
    expect(attempts, 2);
  });

  test('cancelling before preparation starts prevents the request', () async {
    var creations = 0;
    final warmup = MahubiriPlaybackWarmup<_Resource>(
      create: (_) async {
        creations++;
        return _Resource();
      },
      release: (_) async {},
    );
    final pending = warmup.prepare();
    final cancelled = expectLater(
      pending,
      throwsA(isA<MahubiriPreparationCancelled>()),
    );
    await warmup.discard();
    await cancelled;
    expect(creations, 0);
  });
}
