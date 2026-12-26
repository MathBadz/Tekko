// Times real frames and compares them with the rate the phone claims.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../data/services/platform_service.dart';
import '../../../domain/benchmark/statistics.dart';
import '../../../domain/models/hardware_test.dart';
import '../../core/app_scope.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';

class FrameRateReading {
  const FrameRateReading({required this.hertz, required this.latePercent});

  factory FrameRateReading.fromTimestamps(List<Duration> timestamps) {
    final gaps = [
      for (var i = 1; i < timestamps.length; i++)
        (timestamps[i] - timestamps[i - 1]).inMicroseconds.toDouble(),
    ];
    final typical = median(gaps);
    final late = gaps.where((gap) => gap > typical * _lateFactor).length;
    return FrameRateReading(
      hertz: Duration.microsecondsPerSecond / typical,
      latePercent: late * 100 / gaps.length,
    );
  }

  /// Half a frame over the usual gap means the next refresh was missed.
  static const _lateFactor = 1.5;

  final double hertz;
  final double latePercent;
}

class RefreshRateTestScreen extends StatefulWidget {
  const RefreshRateTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<RefreshRateTestScreen> createState() => _RefreshRateTestScreenState();
}

class _RefreshRateTestScreenState extends State<RefreshRateTestScreen>
    with SingleTickerProviderStateMixin {
  static const _measureFor = Duration(seconds: 3);
  static const _settleFor = Duration(milliseconds: 600);
  static const _sweepPeriodMs = 1600;

  late final Ticker _ticker = createTicker(_onFrame);
  late final PlatformService _platform = AppScope.of(context).platform;
  final _position = ValueNotifier<double>(0);
  final _timestamps = <Duration>[];
  FrameRateReading? _reading;

  @override
  void initState() {
    super.initState();
    unawaited(_platform.preferFastestDisplay(enabled: true));
    unawaited(_ticker.start());
  }

  @override
  void dispose() {
    unawaited(_platform.preferFastestDisplay(enabled: false));
    _ticker.dispose();
    _position.dispose();
    super.dispose();
  }

  void _onFrame(Duration elapsed) {
    final phase =
        (elapsed.inMilliseconds % (_sweepPeriodMs * 2)) / _sweepPeriodMs;
    _position.value = phase <= 1 ? phase : 2 - phase;
    if (_reading != null || elapsed < _settleFor) return;
    _timestamps.add(elapsed);
    if (elapsed >= _settleFor + _measureFor && _timestamps.length > 2) {
      setState(() => _reading = FrameRateReading.fromTimestamps(_timestamps));
    }
  }

  @override
  Widget build(BuildContext context) {
    final reading = _reading;
    final claimed = AppScope.of(context).checks.device.maxRefreshRate;
    final claimedText = claimed == null ? null : '${claimed.round()} Hz';
    return TestScaffold(
      test: HardwareTest.refreshRate,
      guided: widget.guided,
      canJudge: reading != null,
      measurements: () => {
        if (reading != null) 'Measured': '${reading.hertz.round()} Hz',
        if (claimedText != null) 'Highest supported': claimedText,
      },
      instructions:
          'Watch the block. It should glide without tearing or stutter. '
          'Power saving can hold the screen at 60 Hz.',
      children: [
        SizedBox(
          height: 72,
          child: ColoredBox(
            color: context.colors.mat,
            child: ValueListenableBuilder(
              valueListenable: _position,
              builder: (context, position, child) => Align(
                alignment: Alignment(position * 2 - 1, 0),
                child: child,
              ),
              child: const SizedBox.square(
                dimension: 72,
                child: ColoredBox(color: TekkoColors.kapton),
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.l),
        Text(
          reading == null ? 'Measuring' : '${reading.hertz.round()} Hz',
          style: reading == null
              ? context.type.headlineMedium
              : context.type.displayLarge,
        ),
        const SizedBox(height: Space.m),
        ReadingPanel(
          children: [
            ReadingRow(
              label: 'Highest rate this phone reports',
              value: claimedText,
            ),
            ReadingRow(
              label: 'Late frames',
              value: reading == null
                  ? 'Measuring'
                  : '${reading.latePercent.toStringAsFixed(1)}%',
            ),
          ],
        ),
      ],
    );
  }
}
