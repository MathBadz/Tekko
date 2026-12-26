// Saves a large file of known data, then reads it from the storage chip and
// compares every word.

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../../domain/diagnostics/diagnostics_config.dart';
import '../../domain/diagnostics/memory_pattern.dart';
import '../../domain/models/integrity.dart';
import 'isolate_worker.dart';
import 'uncached_file.dart';

/// Must be a top-level or static function so it can be sent to an isolate.
typedef BlockFileOpener = BlockFile Function(String path, int bufferBytes);

BlockFile _openUncached(String path, int bufferBytes) =>
    UncachedFile.create(path, bufferBytes: bufferBytes);

class StorageCheck {
  const StorageCheck({this.open = _openUncached});

  final BlockFileOpener open;

  static const _fileName = 'tekko_storage_check.bin';

  /// Ends with an update that carries the result.
  Stream<CheckProgress> run(
    String directory,
    int bytes,
    CancelToken token,
  ) async* {
    final path = '$directory${Platform.pathSeparator}$_fileName';
    String? failure;
    try {
      await for (final update in runStoppableWorker(
        _entry(open, path, bytes),
        token,
      )) {
        if (update is String) {
          failure = update;
        } else {
          yield update! as CheckProgress;
        }
      }
      if (failure != null) throw CheckNotRun(failure);
    } on StateError {
      throw const CheckNotRun('The storage test stopped unexpectedly.');
    } finally {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    }
  }

  static void Function(SendPort) _entry(
    BlockFileOpener open,
    String path,
    int bytes,
  ) =>
      (results) => _work(results, open, path, bytes);

  static Future<void> _work(
    SendPort results,
    BlockFileOpener open,
    String path,
    int bytes,
  ) async {
    const blockBytes = DiagnosticsConfig.storageBlockBytes;
    const wordsPerBlock = blockBytes ~/ 4;
    // Every word gets a value made from its position, so a block that comes
    // back from the wrong place is caught as well as a damaged one.
    const pattern = MemoryPattern.positions;
    final commands = ReceivePort();
    var isStopping = false;
    commands.listen((_) => isStopping = true);
    results.send(commands.sendPort);

    final blocks = bytes ~/ blockBytes;
    var done = 0;
    Future<bool> advance(String step) async {
      results.send(CheckProgress(++done / (blocks * 2), step));
      await Future<void>.delayed(Duration.zero);
      return !isStopping;
    }

    BlockFile? file;
    try {
      final watch = Stopwatch()..start();
      file = open(path, blockBytes);
      final Uint32List words = file.buffer.buffer.asUint32List(
        file.buffer.offsetInBytes,
        wordsPerBlock,
      );
      for (var block = 0; block < blocks; block++) {
        pattern.fill(words, block * wordsPerBlock);
        file.write(block * blockBytes, blockBytes);
        if (!await advance('Saving the test file')) return;
      }
      file
        ..sync()
        ..dropCache();

      var wrong = 0;
      var unreadable = 0;
      for (var block = 0; block < blocks; block++) {
        try {
          file.read(block * blockBytes, blockBytes);
          wrong += pattern.countWrong(words, block * wordsPerBlock);
        } on StorageException {
          unreadable++;
        }
        if (!await advance('Reading it back')) return;
      }
      results.send(
        CheckProgress(
          1,
          'Done',
          result: IntegrityResult(
            testedBytes: blocks * blockBytes,
            wrongWords: wrong,
            unreadableBlocks: unreadable,
            took: watch.elapsed,
          ),
        ),
      );
    } on StorageException catch (error) {
      // Failing to save is usually a full drive, not a faulty one.
      results.send('${error.message} Free some space and try again.');
    } finally {
      file?.close();
      commands.close();
    }
  }
}
