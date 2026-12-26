// Runs benchmark jobs off the UI thread and lets the user cancel them.

import 'dart:async';
import 'dart:isolate';

class BenchmarkCancelled implements Exception {
  const BenchmarkCancelled();
}

/// Shared by every job in a run. Cancelling stops all of them.
class CancelToken {
  final _callbacks = <void Function()>{};
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    for (final callback in _callbacks.toList()) {
      callback();
    }
    _callbacks.clear();
  }

  /// Calls [callback] on cancel. Returns a function that stops listening.
  void Function() onCancel(void Function() callback) {
    if (_isCancelled) {
      callback();
    } else {
      _callbacks.add(callback);
    }
    return () => _callbacks.remove(callback);
  }

  void throwIfCancelled() {
    if (_isCancelled) throw const BenchmarkCancelled();
  }

  /// Waits, but gives up as soon as the run is cancelled.
  Future<void> pause(Duration duration) async {
    throwIfCancelled();
    final done = Completer<void>();
    final timer = Timer(duration, done.complete);
    void stop() {
      timer.cancel();
      if (!done.isCompleted) done.completeError(const BenchmarkCancelled());
    }

    _callbacks.add(stop);
    try {
      await done.future;
    } finally {
      _callbacks.remove(stop);
    }
  }
}

/// Starts [entry] in its own isolate and streams back what it sends. The stream
/// ends when the isolate finishes and fails if it crashes or is cancelled.
///
/// [entry] receives a port to send results to, and must be a top-level or
/// static function, or a closure that captures only sendable values.
Stream<Object?> runWorker(
  void Function(SendPort results) entry,
  CancelToken token,
) {
  final messages = ReceivePort();
  final exits = ReceivePort();
  final errors = ReceivePort();
  final output = StreamController<Object?>();
  Isolate? isolate;
  var isFinished = false;
  late final void Function() cancel;

  void finish([Object? error]) {
    if (isFinished) return;
    isFinished = true;
    token._callbacks.remove(cancel);
    isolate?.kill(priority: Isolate.immediate);
    messages.close();
    exits.close();
    errors.close();
    if (error != null) output.addError(error);
    unawaited(output.close());
  }

  cancel = () => finish(const BenchmarkCancelled());
  output.onCancel = finish;
  messages.listen(output.add);
  errors.listen(
    (error) => finish(StateError('Worker failed: ${(error as List)[0]}')),
  );
  // Let messages that are already queued arrive before closing.
  exits.listen((_) => Timer.run(finish));

  if (token.isCancelled) {
    scheduleMicrotask(cancel);
    return output.stream;
  }
  token._callbacks.add(cancel);
  Isolate.spawn(
    entry,
    messages.sendPort,
    onExit: exits.sendPort,
    onError: errors.sendPort,
  ).then((spawned) {
    isolate = spawned;
    if (isFinished) spawned.kill(priority: Isolate.immediate);
  }, onError: (Object error) => finish(error));
  return output.stream;
}

/// Like [runWorker], for jobs that hold memory or an open file and so must not
/// be killed. [entry] sends a port first; a message on it asks the job to stop.
/// Cancel through [token], not by dropping the stream.
Stream<Object?> runStoppableWorker(
  void Function(SendPort results) entry,
  CancelToken token,
) async* {
  SendPort? stop;
  var stopWanted = false;
  final forget = token.onCancel(() {
    stopWanted = true;
    stop?.send(null);
  });
  try {
    await for (final message in runWorker(entry, CancelToken())) {
      if (message is SendPort) {
        stop = message;
        if (stopWanted) message.send(null);
      } else {
        yield message;
      }
    }
    token.throwIfCancelled();
  } finally {
    forget();
  }
}
