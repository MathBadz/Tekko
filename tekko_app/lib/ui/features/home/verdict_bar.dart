// How far a check is, with the share that failed in red.

import 'package:flutter/material.dart';

import '../../core/tekko_theme.dart';

/// Repeats the count written above it, so screen readers skip it.
class VerdictBar extends StatelessWidget {
  const VerdictBar({
    super.key,
    required this.passed,
    required this.failed,
    required this.total,
  });

  static const _height = 6.0;

  final int passed;
  final int failed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rest = total - passed - failed;
    Widget share(int flex, Color color) => Expanded(
      flex: flex,
      child: ColoredBox(color: color),
    );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_height / 2),
        child: SizedBox(
          height: _height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (failed > 0) share(failed, colors.fail),
              if (passed > 0) share(passed, colors.pass),
              if (rest > 0) share(rest, colors.line),
            ],
          ),
        ),
      ),
    );
  }
}
