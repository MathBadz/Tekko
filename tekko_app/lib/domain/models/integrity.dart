// Progress and outcome of a write-and-read-back test.

class IntegrityResult {
  const IntegrityResult({
    required this.testedBytes,
    required this.wrongWords,
    required this.took,
    this.unreadableBlocks = 0,
  });

  final int testedBytes;

  /// Words that came back different from what was written.
  final int wrongWords;

  /// Blocks that could not be read back at all.
  final int unreadableBlocks;
  final Duration took;

  bool get passed => wrongWords == 0 && unreadableBlocks == 0;
}

class CheckProgress {
  const CheckProgress(this.fraction, this.step, {this.result});

  /// 0 to 1.
  final double fraction;
  final String step;

  /// Set on the last update only.
  final IntegrityResult? result;
}

/// The test could not run, which says nothing about the phone's health.
class CheckNotRun implements Exception {
  const CheckNotRun(this.message);

  final String message;

  @override
  String toString() => message;
}
