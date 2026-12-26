// The phone being checked, and the pages that only read from it.

import 'package:flutter/material.dart';

import '../../../domain/models/device_info.dart';
import '../../core/tekko_theme.dart';
import '../benchmark/benchmark_screen.dart';
import '../details/details_screen.dart';
import '../live/live_screen.dart';
import '../report/history_screen.dart';

void _open(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.device});

  static const _bytesPerGigabyte = 1e9;
  static const _noBreakSpace = '\u00A0';

  final DeviceInfo device;

  String get _specs => [
    device.osLabel,
    if (device.ramBytes case final ram?)
      '${(ram / _bytesPerGigabyte).round()} GB memory',
    if (device.storageTotalBytes case final storage?)
      '${(storage / _bytesPerGigabyte).round()} GB storage',
  ].map((spec) => spec.replaceAll(' ', _noBreakSpace)).join('  ·  ');

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text('Tekko', style: context.type.headlineSmall),
          // The rest of the row, so large text can wrap the label.
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _open(context, const HistoryScreen()),
                child: const Text('Past checks'),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.s),
      Text(device.displayName, style: context.type.headlineMedium),
      const SizedBox(height: Space.xs),
      Text(
        _specs,
        style: context.figures.copyWith(
          fontSize: 12,
          color: context.colors.inkMuted,
        ),
      ),
    ],
  );
}

class ToolLinks extends StatelessWidget {
  const ToolLinks({super.key, this.score});

  /// The last benchmark score of this check.
  final int? score;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    children: [
      TextButton(
        onPressed: () => _open(context, const DetailsScreen()),
        child: const Text('Phone details'),
      ),
      TextButton(
        onPressed: () => _open(context, const LiveScreen()),
        child: const Text('Live stats'),
      ),
      TextButton(
        onPressed: () => _open(context, const BenchmarkScreen()),
        child: Text(score == null ? 'Benchmark' : 'Benchmark $score'),
      ),
    ],
  );
}
