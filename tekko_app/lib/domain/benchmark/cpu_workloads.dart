// CPU workloads. Each does a fixed amount of work and returns a checksum, so a
// wrong answer is caught instead of being scored.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'sha256.dart';

/// Changing any input size here changes the score. See BenchmarkConfig.version.
enum CpuWorkload {
  hashing('Hashing', _hashing),
  compression('Compression', _compression),
  routing('Route finding', _routing),
  textProcessing('Text processing', _textProcessing),
  physics('Physics', _physics),
  matrix('Matrix maths', _matrix),
  imageBlur('Image blur', _imageBlur);

  const CpuWorkload(this.label, this.runOnce);

  final String label;
  final int Function() runOnce;
}

/// Repeatable pseudo-random numbers (xorshift32); `Random` may change between
/// SDK releases, which would silently change the inputs.
class SeededSequence {
  SeededSequence(int seed) : _state = seed;

  int _state;

  int next(int limit) {
    _state ^= (_state << 13) & 0xffffffff;
    _state ^= _state >> 17;
    _state ^= (_state << 5) & 0xffffffff;
    return _state % limit;
  }
}

final Uint8List _hashInput = () {
  final sequence = SeededSequence(0x51ab3);
  return Uint8List.fromList(
    List.generate(64 * 1024, (_) => sequence.next(256)),
  );
}();

int _hashing() => sha256(_hashInput)[0];

final Uint8List _textInput = () {
  const words = [
    'screen', 'battery', 'solder', 'flex', 'connector', 'digitizer', //
    'speaker', 'antenna', 'shield', 'charge', 'port', 'board', 'heat',
  ];
  final sequence = SeededSequence(0x7e44);
  final buffer = StringBuffer();
  while (buffer.length < 96 * 1024) {
    buffer
      ..write(words[sequence.next(words.length)])
      ..write(sequence.next(9) == 0 ? '.\n' : ' ');
  }
  return ascii.encode(buffer.toString());
}();

int _compression() {
  final codec = ZLibCodec(level: 6);
  final restored = codec.decode(codec.encode(_textInput));
  // The compressed size may differ between zlib builds; the round trip may not.
  var sum = restored.length;
  for (var i = 0; i < restored.length; i += 97) {
    sum = (sum * 31 + restored[i]) & 0x3fffffff;
  }
  return sum;
}

const _gridSide = 96;

final Uint8List _gridCosts = () {
  final sequence = SeededSequence(0x2f1d);
  return Uint8List.fromList(
    List.generate(_gridSide * _gridSide, (_) => 1 + sequence.next(9)),
  );
}();

/// Dijkstra's shortest path across a weighted grid with a binary heap.
int _routing() {
  const cells = _gridSide * _gridSide;
  const unreached = 0x3fffffff;
  final distance = Int32List(cells)..fillRange(0, cells, unreached);
  // Each heap entry packs distance and cell: distance * cells + cell.
  final heap = Int64List(cells * 4 + 1);
  var size = 0;

  void push(int entry) {
    var i = ++size;
    while (i > 1 && heap[i >> 1] > entry) {
      heap[i] = heap[i >> 1];
      i >>= 1;
    }
    heap[i] = entry;
  }

  int pop() {
    final top = heap[1];
    final last = heap[size--];
    var i = 1;
    while (i * 2 <= size) {
      var child = i * 2;
      if (child < size && heap[child + 1] < heap[child]) child++;
      if (heap[child] >= last) break;
      heap[i] = heap[child];
      i = child;
    }
    heap[i] = last;
    return top;
  }

  distance[0] = 0;
  push(0);
  while (size > 0) {
    final entry = pop();
    final cell = entry % cells;
    final travelled = entry ~/ cells;
    if (travelled > distance[cell]) continue;
    final column = cell % _gridSide;

    void visit(int next) {
      final total = travelled + _gridCosts[next];
      if (total < distance[next]) {
        distance[next] = total;
        push(total * cells + next);
      }
    }

    if (column > 0) visit(cell - 1);
    if (column < _gridSide - 1) visit(cell + 1);
    if (cell >= _gridSide) visit(cell - _gridSide);
    if (cell < cells - _gridSide) visit(cell + _gridSide);
  }
  return distance[cells - 1];
}

final String _jsonInput = () {
  final sequence = SeededSequence(0x90c1);
  return jsonEncode([
    for (var i = 0; i < 400; i++)
      {
        'job': i,
        'model': 'Phone ${sequence.next(40)}',
        'faults': [for (var j = 0; j < 4; j++) 'part-${sequence.next(200)}'],
        'price': sequence.next(50000),
        'done': sequence.next(2) == 0,
      },
  ]);
}();

int _textProcessing() {
  final jobs = (jsonDecode(_jsonInput) as List).cast<Map<String, dynamic>>();
  final counts = <String, int>{};
  for (final job in jobs) {
    for (final fault in job['faults'] as List) {
      counts.update(fault as String, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  jobs.sort((a, b) {
    final byPrice = (a['price'] as int).compareTo(b['price'] as int);
    return byPrice != 0
        ? byPrice
        : (a['job'] as int).compareTo(b['job'] as int);
  });
  return jsonEncode(jobs).length * 1000 + counts.length;
}

/// Gravitational simulation of a small star cluster.
int _physics() {
  const bodies = 48;
  const steps = 12;
  const timeStep = 0.01;
  final sequence = SeededSequence(0x3c77);
  double unit() => sequence.next(20001) / 10000 - 1;
  final position = Float64List.fromList(
    List.generate(bodies * 3, (_) => unit()),
  );
  final velocity = Float64List(bodies * 3);

  for (var step = 0; step < steps; step++) {
    for (var i = 0; i < bodies; i++) {
      final xi = position[i * 3];
      final yi = position[i * 3 + 1];
      final zi = position[i * 3 + 2];
      var ax = 0.0, ay = 0.0, az = 0.0;
      for (var j = 0; j < bodies; j++) {
        final dx = position[j * 3] - xi;
        final dy = position[j * 3 + 1] - yi;
        final dz = position[j * 3 + 2] - zi;
        final squared = dx * dx + dy * dy + dz * dz + 0.01;
        final pull = 1 / (squared * math.sqrt(squared));
        ax += dx * pull;
        ay += dy * pull;
        az += dz * pull;
      }
      velocity[i * 3] += ax * timeStep;
      velocity[i * 3 + 1] += ay * timeStep;
      velocity[i * 3 + 2] += az * timeStep;
    }
    for (var i = 0; i < position.length; i++) {
      position[i] += velocity[i] * timeStep;
    }
  }
  var sum = 0.0;
  for (final value in position) {
    sum += value.abs();
  }
  // Rounded coarsely so harmless last-digit differences between chips pass.
  return (sum * 1000).round();
}

int _matrix() {
  const n = 72;
  final a = Float64List(n * n);
  final b = Float64List(n * n);
  final result = Float64List(n * n);
  for (var i = 0; i < n * n; i++) {
    a[i] = (i % 17) * 0.5;
    b[i] = (i % 13) * 0.25;
  }
  for (var row = 0; row < n; row++) {
    for (var k = 0; k < n; k++) {
      final factor = a[row * n + k];
      for (var column = 0; column < n; column++) {
        result[row * n + column] += factor * b[k * n + column];
      }
    }
  }
  var trace = 0.0;
  for (var i = 0; i < n; i++) {
    trace += result[i * n + i];
  }
  return (trace * 100).round();
}

/// Two-pass Gaussian blur of a greyscale image.
int _imageBlur() {
  const side = 160;
  const radius = 4;
  final kernel = Float64List(radius * 2 + 1);
  var total = 0.0;
  for (var i = -radius; i <= radius; i++) {
    total += kernel[i + radius] = math.exp(-(i * i) / (2.0 * radius));
  }
  var source = Float64List(side * side);
  for (var i = 0; i < source.length; i++) {
    source[i] = ((i * 7919) % 256).toDouble();
  }
  // Blurring rows while writing columns transposes, so two passes do both axes.
  for (var pass = 0; pass < 2; pass++) {
    final target = Float64List(side * side);
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        var sum = 0.0;
        for (var k = -radius; k <= radius; k++) {
          final sampleX = math.max(0, math.min(side - 1, x + k));
          sum += source[y * side + sampleX] * kernel[k + radius];
        }
        target[x * side + y] = sum / total;
      }
    }
    source = target;
  }
  var checksum = 0.0;
  for (var i = 0; i < source.length; i += 53) {
    checksum += source[i];
  }
  return checksum.round();
}
