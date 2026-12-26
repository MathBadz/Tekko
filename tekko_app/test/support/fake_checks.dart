// Stand-ins for the RAM and storage tests: a file that can be made faulty, and
// a memory check that finishes at once.

import 'dart:io';
import 'dart:typed_data';

import 'package:tekko_app/data/services/isolate_worker.dart';
import 'package:tekko_app/data/services/memory_check.dart';
import 'package:tekko_app/data/services/storage_check.dart';
import 'package:tekko_app/data/services/uncached_file.dart';
import 'package:tekko_app/domain/models/integrity.dart';

const _passed = IntegrityResult(
  testedBytes: 1000000000,
  wrongWords: 0,
  took: Duration(seconds: 3),
);

class FakeMemoryCheck implements MemoryCheck {
  const FakeMemoryCheck({this.result = _passed});

  final IntegrityResult result;

  @override
  Stream<CheckProgress> run(int bytes, CancelToken token) =>
      Stream.value(CheckProgress(1, 'Done', result: result));
}

class FakeStorageCheck implements StorageCheck {
  const FakeStorageCheck();

  @override
  BlockFileOpener get open => openHealthy;

  @override
  Stream<CheckProgress> run(String directory, int bytes, CancelToken token) =>
      Stream.value(const CheckProgress(1, 'Done', result: _passed));
}

/// Keeps the file on disk with Dart's own calls, which work on any computer.
class _PlainFile implements BlockFile {
  _PlainFile(String path, int bufferBytes, {this.damage, this.isFull = false})
    : buffer = Uint8List(bufferBytes),
      _file = File(path).openSync(mode: FileMode.write);

  final RandomAccessFile _file;
  final void Function(int offset, Uint8List data)? damage;
  final bool isFull;

  @override
  final Uint8List buffer;

  @override
  void write(int offset, int length) {
    if (isFull) throw const StorageException('Writing the test file failed.');
    _file
      ..setPositionSync(offset)
      ..writeFromSync(buffer, 0, length);
  }

  @override
  void read(int offset, int length) {
    _file
      ..setPositionSync(offset)
      ..readIntoSync(buffer, 0, length);
    damage?.call(offset, buffer);
  }

  @override
  void sync() => _file.flushSync();

  @override
  void dropCache() {}

  @override
  void close() => _file.closeSync();
}

// Top-level functions, so they can be sent to the worker isolate.
BlockFile openHealthy(String path, int bytes) => _PlainFile(path, bytes);

BlockFile openWithBadByte(String path, int bytes) => _PlainFile(
  path,
  bytes,
  damage: (offset, data) {
    if (offset == 0) data[100] ^= 1;
  },
);

BlockFile openUnreadable(String path, int bytes) => _PlainFile(
  path,
  bytes,
  damage: (offset, data) {
    if (offset == 0) throw const StorageException('Reading failed.');
  },
);

BlockFile openFull(String path, int bytes) =>
    _PlainFile(path, bytes, isFull: true);
