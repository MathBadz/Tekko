// Fills borrowed memory with patterns and reads them back, off the UI thread.

import 'dart:async';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import '../../domain/diagnostics/diagnostics_config.dart';
import '../../domain/diagnostics/memory_pattern.dart';
import '../../domain/models/integrity.dart';
import 'isolate_worker.dart';
import 'native_memory.dart';

class MemoryCheck {
  const MemoryCheck();

  /// Ends with an update that carries the result.
  Stream<CheckProgress> run(int bytes, CancelToken token) async* {
    try {
      var hasUpdates = false;
      await for (final update in runStoppableWorker(_entry(bytes), token)) {
        hasUpdates = true;
        yield update! as CheckProgress;
      }
      if (!hasUpdates) {
        throw const CheckNotRun(
          'No memory could be borrowed. Close other apps and try again.',
        );
      }
    } on StateError {
      throw const CheckNotRun('The RAM test stopped unexpectedly.');
    }
  }

  static void Function(SendPort) _entry(int bytes) =>
      (results) => _work(results, bytes);

  static Future<void> _work(SendPort results, int bytes) async {
    const blockBytes = DiagnosticsConfig.memoryBlockBytes;
    const wordsPerBlock = blockBytes ~/ 4;
    final commands = ReceivePort();
    var isStopping = false;
    commands.listen((_) => isStopping = true);
    results.send(commands.sendPort);

    final blocks = <Pointer<Uint8>>[];
    try {
      final watch = Stopwatch()..start();
      // The system may grant less than asked; test what it does grant.
      while (blocks.length < bytes ~/ blockBytes) {
        final block = allocateBytes(blockBytes);
        if (block == null) break;
        blocks.add(block);
      }
      if (blocks.isEmpty) return;

      final views = <Uint32List>[
        for (final block in blocks)
          block.cast<Uint32>().asTypedList(wordsPerBlock),
      ];
      // Each pattern writes every block, then reads every block back.
      final steps = MemoryPattern.values.length * views.length * 2;
      var done = 0;
      var wrong = 0;

      // Lets a stop request arrive between blocks.
      Future<bool> advance(String step) async {
        results.send(CheckProgress(++done / steps, step));
        await Future<void>.delayed(Duration.zero);
        return !isStopping;
      }

      for (final pattern in MemoryPattern.values) {
        for (final (index, words) in views.indexed) {
          pattern.fill(words, index * wordsPerBlock);
          if (!await advance('Writing: ${pattern.label}')) return;
        }
        for (final (index, words) in views.indexed) {
          wrong += pattern.countWrong(words, index * wordsPerBlock);
          if (!await advance('Reading back: ${pattern.label}')) return;
        }
      }
      results.send(
        CheckProgress(
          1,
          'Done',
          result: IntegrityResult(
            testedBytes: blocks.length * blockBytes,
            wrongWords: wrong,
            took: watch.elapsed,
          ),
        ),
      );
    } finally {
      blocks.forEach(releaseBytes);
      commands.close();
    }
  }
}
