// One JSON document on disk, replaced whole so a crash cannot leave half of it.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

class JsonFile {
  JsonFile(String directory, String name)
    : _file = File('$directory${Platform.pathSeparator}$name');

  final File _file;
  Future<void> _pendingWrite = Future.value();

  /// Passes the saved document to [apply]. An unreadable file is set aside, not
  /// overwritten, so it can be recovered.
  Future<void> read(void Function(Map<String, Object?> json) apply) async {
    if (!_file.existsSync()) return;
    try {
      apply((jsonDecode(await _file.readAsString()) as Map).cast());
    } on Object catch (error) {
      debugPrint('Could not read ${_file.path}: $error');
      await _file.rename('${_file.path}.unreadable');
    }
  }

  /// Writes queue up, so an older one never lands after a newer one.
  void write(Map<String, Object?> json) {
    final text = jsonEncode(json);
    _pendingWrite = _pendingWrite.then((_) => _save(text));
  }

  Future<void> _save(String text) async {
    try {
      final temporary = File('${_file.path}.tmp');
      await temporary.writeAsString(text, flush: true);
      // Renaming is atomic.
      await temporary.rename(_file.path);
    } on FileSystemException catch (error) {
      debugPrint('Could not save ${_file.path}: $error');
    }
  }

  /// Completes once every write so far is on disk.
  Future<void> flush() => _pendingWrite;
}
