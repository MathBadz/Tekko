// Memory bandwidth and latency.

import 'dart:typed_data';

import 'cpu_workloads.dart' show SeededSequence;

/// Copies one large buffer to another. The buffers must be several times bigger
/// than the processor cache or this measures the cache.
class MemoryCopy {
  MemoryCopy(int bytes)
    : _source = Uint8List(bytes)..fillRange(0, bytes, 0x5a),
      _target = Uint8List(bytes);

  final Uint8List _source;
  final Uint8List _target;

  int get bytesPerRun => _source.length;

  int run() {
    _target.setRange(0, _source.length, _source);
    return _target[_target.length >> 1];
  }
}

/// Follows a random chain through memory. Each read depends on the last, so the
/// processor cannot fetch ahead and the time per hop is the real latency.
class PointerChase {
  PointerChase(int bytes) : _next = Int32List(bytes ~/ 4) {
    final slots = _next.length ~/ _stride;
    final order = Int32List(slots);
    for (var i = 0; i < slots; i++) {
      order[i] = i;
    }
    final sequence = SeededSequence(0x6b8b);
    for (var i = slots - 1; i > 0; i--) {
      final j = sequence.next(i + 1);
      final swap = order[i];
      order[i] = order[j];
      order[j] = swap;
    }
    for (var i = 0; i < slots; i++) {
      _next[order[i] * _stride] = order[(i + 1) % slots] * _stride;
    }
  }

  /// One hop per 128 bytes, the largest cache line in current phones.
  static const _stride = 32;

  final Int32List _next;

  /// Every reachable position once.
  int get chainLength => _next.length ~/ _stride;

  int run(int hops) {
    var position = 0;
    for (var i = 0; i < hops; i++) {
      position = _next[position];
    }
    return position;
  }
}
