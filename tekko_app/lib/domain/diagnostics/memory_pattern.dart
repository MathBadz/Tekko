// Patterns that are written to memory or storage and read back. Each finds
// faults the others can miss.

import 'dart:typed_data';

import 'diagnostics_config.dart';

enum MemoryPattern {
  zeros('All zeros'),
  ones('All ones'),
  checkerboard('Checkerboard'),
  inverseCheckerboard('Reverse checkerboard'),

  /// Every word holds a value made from its own position, so data that lands in
  /// or comes back from the wrong place does not match.
  positions('Position values');

  const MemoryPattern(this.label);

  final String label;

  static const _oddBits = 0xAAAAAAAA;
  static const _evenBits = 0x55555555;

  /// Spreads neighbouring positions far apart in value.
  static const _spread = 0x9E3779B1;

  int valueAt(int position) => switch (this) {
    zeros => 0,
    ones => 0xFFFFFFFF,
    checkerboard => position.isEven ? _oddBits : _evenBits,
    inverseCheckerboard => position.isEven ? _evenBits : _oddBits,
    positions => _positionValue(position),
  };

  static int _positionValue(int position) =>
      (position * _spread + 1) & 0xFFFFFFFF;

  // The loops below pick the pattern once, not once per word, because a test
  // covers hundreds of millions of words.

  /// [start] is the position of the first word of [words] in the whole test.
  void fill(Uint32List words, int start) {
    if (this == positions) {
      for (var i = 0; i < words.length; i++) {
        words[i] = _positionValue(start + i);
      }
      return;
    }
    // The other patterns repeat every two words.
    final even = valueAt(0);
    final odd = valueAt(1);
    for (var i = 0; i < words.length; i++) {
      words[i] = (start + i).isEven ? even : odd;
    }
  }

  /// How many words no longer hold what [fill] wrote.
  int countWrong(Uint32List words, int start) {
    var wrong = 0;
    if (this == positions) {
      for (var i = 0; i < words.length; i++) {
        if (words[i] != _positionValue(start + i)) wrong++;
      }
      return wrong;
    }
    final even = valueAt(0);
    final odd = valueAt(1);
    for (var i = 0; i < words.length; i++) {
      if (words[i] != ((start + i).isEven ? even : odd)) wrong++;
    }
    return wrong;
  }
}

/// How much memory to borrow, in whole blocks. Null when too little is free for
/// a test that means anything.
int? memoryTestBytes(int? availableBytes, {required bool is32Bit}) {
  if (availableBytes == null) return DiagnosticsConfig.memoryUnknownBytes;
  final share = (availableBytes * DiagnosticsConfig.memoryShare).floor();
  final limit = is32Bit
      ? DiagnosticsConfig.memoryMax32BitBytes
      : DiagnosticsConfig.memoryMaxBytes;
  final wanted = share < limit ? share : limit;
  if (wanted < DiagnosticsConfig.memoryMinBytes) return null;
  return wanted - wanted % DiagnosticsConfig.memoryBlockBytes;
}

/// The largest choice that leaves the reserve free. Null when none fits.
int? largestStorageChoice(int? freeBytes, {required int wanted}) {
  final choices = [
    for (final bytes in DiagnosticsConfig.storageChoices)
      if (bytes <= wanted && fitsInStorage(bytes, freeBytes)) bytes,
  ];
  return choices.isEmpty ? null : choices.last;
}

bool fitsInStorage(int bytes, int? freeBytes) =>
    freeBytes == null ||
    bytes + DiagnosticsConfig.storageReserveBytes <= freeBytes;
