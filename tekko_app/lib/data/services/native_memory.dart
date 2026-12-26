// Memory taken straight from the C library, so it can be handed back the moment
// a job ends instead of waiting for the garbage collector.

import 'dart:ffi';

final _library = DynamicLibrary.process();

final _malloc = _library
    .lookupFunction<Pointer<Void> Function(Size), Pointer<Void> Function(int)>(
      'malloc',
    );

final _free = _library
    .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
      'free',
    );

/// Null when the system refuses.
Pointer<Uint8>? allocateBytes(int bytes) {
  final memory = _malloc(bytes);
  return memory == nullptr ? null : memory.cast<Uint8>();
}

void releaseBytes(Pointer<Uint8> memory) => _free(memory.cast());
