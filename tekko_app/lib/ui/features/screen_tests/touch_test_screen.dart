// The user paints over the whole screen; any gap is a dead area of glass.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/test_result.dart';
import '../../core/app_scope.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'full_screen_route.dart';
import 'touch_grid.dart';

class TouchTestScreen extends StatefulWidget {
  const TouchTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<TouchTestScreen> createState() => _TouchTestScreenState();
}

class _TouchTestScreenState extends State<TouchTestScreen> {
  TouchGrid? _result;

  Map<String, String> _measure(TouchGrid grid) => {
    'Cells reached': '${grid.total - grid.missed} of ${grid.total}',
  };

  Future<void> _open() async {
    final grid = await openFullScreen<TouchGrid>(context, const TouchCanvas());
    if (!mounted || grid == null) return;
    if (grid.isComplete) {
      AppScope.of(
        context,
      ).checks.record(HardwareTest.touch, TestOutcome.passed, _measure(grid));
      Navigator.of(context).pop(true);
    } else {
      setState(() => _result = grid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return TestScaffold(
      test: HardwareTest.touch,
      guided: widget.guided,
      canJudge: result != null,
      measurements: result == null ? null : () => _measure(result),
      instructions:
          'Drag a finger over the whole screen, into the corners. It '
          'passes once every square is filled.',
      children: [
        OutlinedButton.icon(
          onPressed: _open,
          icon: const Icon(Icons.touch_app_rounded),
          label: Text(result == null ? 'Start' : 'Try again'),
        ),
        if (result != null) ...[
          const SizedBox(height: Space.l),
          Notice(
            message:
                '${result.missed} of ${result.total} squares did not respond. '
                'If you covered them, the glass has a dead area.',
          ),
        ],
      ],
    );
  }
}

class TouchCanvas extends StatefulWidget {
  const TouchCanvas({super.key});

  @override
  State<TouchCanvas> createState() => _TouchCanvasState();
}

class _TouchCanvasState extends State<TouchCanvas> {
  /// How long to wait without progress before offering a way out.
  static const _stuckAfter = Duration(seconds: 4);

  /// How long a first back swipe waits for the second.
  static const _secondSwipeWithin = Duration(seconds: 4);

  TouchGrid? _grid;
  Size? _size;
  final _lastPoint = <int, Offset>{};
  Timer? _stuckTimer;
  bool _isStuck = false;
  Timer? _leaveTimer;
  bool _isLeaving = false;
  bool _hasTouched = false;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void dispose() {
    _stuckTimer?.cancel();
    _leaveTimer?.cancel();
    _grid?.dispose();
    super.dispose();
  }

  /// One swipe can be a stroke that began at the edge, so it takes two.
  void _backSwiped() {
    if (_isLeaving) {
      _finish();
      return;
    }
    setState(() => _isLeaving = true);
    _leaveTimer = Timer(
      _secondSwipeWithin,
      () => setState(() => _isLeaving = false),
    );
  }

  void _restartTimer() {
    _stuckTimer?.cancel();
    _stuckTimer = Timer(_stuckAfter, () => setState(() => _isStuck = true));
  }

  TouchGrid _gridFor(Size size) {
    if (_grid == null || _size != size) {
      _grid?.dispose();
      _size = size;
      _grid = TouchGrid.forSize(size);
    }
    return _grid!;
  }

  void _touch(PointerEvent event) {
    if (!_hasTouched) setState(() => _hasTouched = true);
    final grid = _grid!;
    final before = grid.missed;
    final from = _lastPoint[event.pointer] ?? event.localPosition;
    grid.touchLine(from, event.localPosition, _size!);
    _lastPoint[event.pointer] = event.localPosition;
    if (grid.isComplete) {
      _finish();
    } else if (grid.missed < before) {
      _restartTimer();
      if (_isStuck) setState(() => _isStuck = false);
    }
  }

  void _finish() {
    final grid = _grid;
    if (grid == null) return;
    _grid = null; // The result now belongs to the caller.
    _stuckTimer?.cancel();
    Navigator.of(context).pop(grid);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _backSwiped();
    },
    child: Material(
      color: context.colors.mat,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final grid = _gridFor(constraints.biggest);
          return Stack(
            fit: StackFit.expand,
            children: [
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _touch,
                onPointerMove: _touch,
                onPointerUp: (event) => _lastPoint.remove(event.pointer),
                onPointerCancel: (event) => _lastPoint.remove(event.pointer),
                child: CustomPaint(painter: _GridPainter(grid, context.colors)),
              ),
              if (_isLeaving || !_hasTouched)
                _Hint(
                  _isLeaving
                      ? 'Swipe back again to stop'
                      : 'Swipe back to stop',
                ),
              if (_isStuck)
                Center(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: context.colors.surface,
                      foregroundColor: context.colors.ink,
                    ),
                    onPressed: _finish,
                    child: Text('Stop with ${grid.missed} squares left'),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

/// Words over the grid that let touches through to the squares beneath.
class _Hint extends StatelessWidget {
  const _Hint(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: const Alignment(0, -0.5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: Space.cardRadius,
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Text(message, style: context.type.labelLarge),
        ),
      ),
    ),
  );
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.grid, this.colors) : super(repaint: grid);

  final TouchGrid grid;
  final TekkoColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width / grid.columns;
    final height = size.height / grid.rows;
    final empty = Paint()
      ..color = colors.matLine
      ..style = PaintingStyle.stroke;
    final filled = Paint()..color = colors.matAccent;
    for (var row = 0; row < grid.rows; row++) {
      for (var column = 0; column < grid.columns; column++) {
        final cell = Rect.fromLTWH(column * width, row * height, width, height);
        if (grid.isTouched(column, row)) {
          canvas.drawRect(cell.deflate(0.75), filled);
        } else {
          canvas.drawRect(cell.deflate(3), empty);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) =>
      grid != oldDelegate.grid || colors != oldDelegate.colors;
}
