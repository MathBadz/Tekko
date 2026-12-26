// Measures network round trips with TCP connections, because phones do not let
// apps send ordinary pings.

import 'dart:async';
import 'dart:io';

import '../../domain/models/wireless.dart';

abstract final class LatencyConfig {
  static const internetHost = '1.1.1.1';
  static const internetPort = 443;

  /// Routers usually answer on DNS. A refusal still counts as an answer.
  static const routerPort = 53;
  static const attempts = 10;
  static const timeout = Duration(seconds: 2);
  static const spacing = Duration(milliseconds: 150);
}

class LatencyService {
  const LatencyService();

  static const _refusedCodes = {
    111, // Android
    61, // iOS
  };

  /// Both stop early, with fewer samples, once [isCancelled] returns true.
  Future<LatencyReading> measureInternet({
    required bool Function() isCancelled,
  }) => _measure(
    LatencyConfig.internetHost,
    LatencyConfig.internetPort,
    isCancelled,
  );

  Future<LatencyReading> measureRouter(
    String gateway, {
    required bool Function() isCancelled,
  }) => _measure(gateway, LatencyConfig.routerPort, isCancelled);

  Future<LatencyReading> _measure(
    String host,
    int port,
    bool Function() isCancelled,
  ) async {
    final samples = <double?>[];
    for (var i = 0; i < LatencyConfig.attempts && !isCancelled(); i++) {
      samples.add(await _attempt(host, port));
      await Future<void>.delayed(LatencyConfig.spacing);
    }
    return LatencyReading.fromSamples(samples);
  }

  Future<double?> _attempt(String host, int port) async {
    final watch = Stopwatch()..start();
    try {
      final socket = await Socket.connect(
        host,
        port,
        timeout: LatencyConfig.timeout,
      );
      final elapsed = watch.elapsedMicroseconds / 1000;
      socket.destroy();
      return elapsed;
    } on SocketException catch (error) {
      final wasRefused = _refusedCodes.contains(error.osError?.errorCode);
      return wasRefused ? watch.elapsedMicroseconds / 1000 : null;
    }
  }
}
