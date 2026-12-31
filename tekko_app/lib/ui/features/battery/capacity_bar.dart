// A battery's remaining capacity against the point where it gets replaced.

import 'package:flutter/material.dart';

import '../../../domain/diagnostics/diagnostics_config.dart';
import '../../core/tekko_theme.dart';

class CapacityBar extends StatelessWidget {
  const CapacityBar({super.key, required this.percent, required this.isWorn});

  static const _barHeight = 12.0;
  static const _markHeight = 20.0;
  static const _markWidth = 2.0;
  static const _radius = BorderRadius.all(Radius.circular(_barHeight / 2));

  /// Share of the designed capacity, which a new battery can exceed.
  final double percent;
  final bool isWorn;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const mark = DiagnosticsConfig.batteryWornPercent;
    Widget bar(Color color) => SizedBox(
      height: _barHeight,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, borderRadius: _radius),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The words below say what the bar shows.
        ExcludeSemantics(
          child: SizedBox(
            height: _markHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                bar(colors.line),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: (percent / 100).clamp(0.0, 1.0),
                    child: bar(isWorn ? colors.warn : colors.pass),
                  ),
                ),
                // Alignment runs from -1 at the left edge to 1 at the right.
                Align(
                  alignment: const Alignment(mark / 100 * 2 - 1, 0),
                  child: SizedBox(
                    width: _markWidth,
                    height: _markHeight,
                    child: ColoredBox(color: colors.ink),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(
          isWorn
              ? 'Below $mark%, the usual point to replace it'
              : 'Usually replaced below $mark%',
          style: context.type.bodyMedium?.copyWith(
            color: isWorn ? colors.warn : colors.inkMuted,
          ),
        ),
      ],
    );
  }
}
