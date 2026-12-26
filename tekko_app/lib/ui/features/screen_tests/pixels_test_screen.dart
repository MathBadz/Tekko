// Fills the screen with plain colours and gradients so faults stand out.

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'full_screen_route.dart';

enum _Pattern {
  white('White', 'Dust, dark spots, yellow tint', [Color(0xFFFFFFFF)]),
  black('Black', 'Pixels stuck on, light leaks', [Color(0xFF000000)]),
  red('Red', 'Dead red sub-pixels', [Color(0xFFFF0000)]),
  green('Green', 'Dead green sub-pixels', [Color(0xFF00FF00)]),
  blue('Blue', 'Dead blue sub-pixels', [Color(0xFF0000FF)]),
  grey('Mid grey', 'Burn-in and uneven patches', [Color(0xFF808080)]),
  darkGrey('Dark grey', 'Green or pink tint on OLED', [Color(0xFF161616)]),
  gradient('Gradient', 'Visible steps between shades', [
    Color(0xFF000000),
    Color(0xFFFFFFFF),
  ]);

  const _Pattern(this.label, this.reveals, this.colors);

  final String label;
  final String reveals;
  final List<Color> colors;
}

class PixelsTestScreen extends StatefulWidget {
  const PixelsTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<PixelsTestScreen> createState() => _PixelsTestScreenState();
}

class _PixelsTestScreenState extends State<PixelsTestScreen> {
  bool _hasLooked = false;

  Future<void> _open() async {
    await openFullScreen<void>(context, const _PatternViewer());
    if (mounted) setState(() => _hasLooked = true);
  }

  @override
  Widget build(BuildContext context) => TestScaffold(
    test: HardwareTest.pixels,
    guided: widget.guided,
    canJudge: _hasLooked,
    instructions:
        'Wipe the glass and turn brightness up. Tap the screen to '
        'move through ${_Pattern.values.length} patterns.',
    children: [
      OutlinedButton.icon(
        onPressed: _open,
        icon: const Icon(Icons.palette_rounded),
        label: Text(_hasLooked ? 'Show patterns again' : 'Show patterns'),
      ),
      const SectionTitle('What to look for'),
      ReadingPanel(
        children: [
          for (final pattern in _Pattern.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: pattern.colors.first,
                      gradient: pattern.colors.length > 1
                          ? LinearGradient(colors: pattern.colors)
                          : null,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: context.colors.line),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 84,
                    child: Text(pattern.label, style: context.type.labelMedium),
                  ),
                  Expanded(
                    child: Text(
                      pattern.reveals,
                      style: context.type.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ],
  );
}

class _PatternViewer extends StatefulWidget {
  const _PatternViewer();

  @override
  State<_PatternViewer> createState() => _PatternViewerState();
}

class _PatternViewerState extends State<_PatternViewer> {
  int _index = 0;

  void _next() {
    if (_index == _Pattern.values.length - 1) {
      Navigator.of(context).pop();
    } else {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pattern = _Pattern.values[_index];
    return Semantics(
      label: '${pattern.label}. Tap for the next pattern.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: pattern.colors.first,
            gradient: pattern.colors.length > 1
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: pattern.colors,
                  )
                : null,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
