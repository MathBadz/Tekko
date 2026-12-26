// The RAM and storage tests, run for real in their worker isolates.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/data/services/isolate_worker.dart';
import 'package:tekko_app/data/services/memory_check.dart';
import 'package:tekko_app/data/services/storage_check.dart';
import 'package:tekko_app/domain/diagnostics/diagnostics_config.dart';
import 'package:tekko_app/domain/models/integrity.dart';

import '../support/fake_checks.dart';

const _bytes = 3 * DiagnosticsConfig.storageBlockBytes;

void main() {
  late Directory directory;

  setUp(() => directory = Directory.systemTemp.createTempSync('tekko_check'));
  tearDown(() => directory.deleteSync(recursive: true));

  Future<IntegrityResult?> storage(BlockFileOpener open) async {
    final updates = await StorageCheck(
      open: open,
    ).run(directory.path, _bytes, CancelToken()).toList();
    return updates.last.result;
  }

  test('storage that returns what was written passes', () async {
    final result = await storage(openHealthy);
    expect(result!.passed, true);
    expect(result.testedBytes, _bytes);
    expect(directory.listSync(), isEmpty);
  });

  test('one changed byte fails the storage test', () async {
    final result = await storage(openWithBadByte);
    expect(result!.wrongWords, 1);
    expect(result.passed, false);
    expect(directory.listSync(), isEmpty);
  });

  test('a block that cannot be read back fails the storage test', () async {
    final result = await storage(openUnreadable);
    expect(result!.unreadableBlocks, 1);
    expect(result.passed, false);
  });

  test('a full drive is reported as not run, not as a fault', () async {
    await expectLater(storage(openFull), throwsA(isA<CheckNotRun>()));
    expect(directory.listSync(), isEmpty);
  });

  test('stopping the storage test removes its file', () async {
    final token = CancelToken();
    final run = const StorageCheck(
      open: openHealthy,
    ).run(directory.path, 64 * DiagnosticsConfig.storageBlockBytes, token);
    await expectLater(
      run.forEach((_) => token.cancel()),
      throwsA(isA<BenchmarkCancelled>()),
    );
    expect(directory.listSync(), isEmpty);
  });

  test('healthy memory passes every pattern', () async {
    const bytes = 2 * DiagnosticsConfig.memoryBlockBytes;
    final updates = await const MemoryCheck()
        .run(bytes, CancelToken())
        .toList();
    final result = updates.last.result!;
    expect(result.passed, true);
    expect(result.testedBytes, bytes);
  });

  test('the RAM test stops when asked', () async {
    final token = CancelToken();
    final run = const MemoryCheck().run(
      2 * DiagnosticsConfig.memoryBlockBytes,
      token,
    );
    await expectLater(
      run.forEach((_) => token.cancel()),
      throwsA(isA<BenchmarkCancelled>()),
    );
  });
}
