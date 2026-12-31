// The phone being checked, and the pages that only read from it.

import 'package:flutter/material.dart';

import '../../../domain/models/device_info.dart';
import '../../core/brand_mark.dart';
import '../../core/tekko_theme.dart';
import '../benchmark/benchmark_screen.dart';
import '../details/details_screen.dart';
import '../live/live_screen.dart';
import '../report/history_screen.dart';
import '../settings/settings_screen.dart';

void _open(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.device});

  static const _bytesPerGigabyte = 1e9;
  static const _noBreakSpace = '\u00A0';
  static const _historyIconSize = 18.0;
  static const _settingsIconSize = 20.0;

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
          const BrandMark(),
          const SizedBox(width: Space.s),
          Text('Tekko', style: context.type.titleMedium),
          // The rest of the row, so large text can wrap the label.
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _open(context, const HistoryScreen()),
                style: TextButton.styleFrom(
                  foregroundColor: context.colors.inkMuted,
                ),
                icon: const Icon(Icons.history_rounded, size: _historyIconSize),
                label: const Text('Past checks'),
              ),
            ),
          ),
          IconButton(
            onPressed: () => _open(context, const SettingsScreen()),
            tooltip: 'Settings',
            color: context.colors.inkMuted,
            icon: const Icon(Icons.settings_outlined, size: _settingsIconSize),
          ),
        ],
      ),
      const SizedBox(height: Space.xs),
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
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    borderRadius: Space.cardRadius,
    clipBehavior: Clip.antiAlias,
    child: Row(
      children: [
        _Tool(Icons.memory_rounded, 'Phone details', const DetailsScreen()),
        _Tool(Icons.show_chart_rounded, 'Live stats', const LiveScreen()),
        _Tool(
          Icons.speed_rounded,
          score == null ? 'Benchmark' : 'Score $score',
          const BenchmarkScreen(),
        ),
      ],
    ),
  );
}

class _Tool extends StatelessWidget {
  const _Tool(this.icon, this.label, this.screen);

  static const _iconSize = 20.0;

  final IconData icon;
  final String label;
  final Widget screen;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: () => _open(context, screen),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: Space.xs),
        child: Column(
          children: [
            Icon(icon, size: _iconSize, color: context.colors.inkMuted),
            const SizedBox(height: Space.xs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: context.type.labelSmall,
            ),
          ],
        ),
      ),
    ),
  );
}
