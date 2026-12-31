// Tekko, the phone with a repair loupe. It greets, then fidgets now and then.

import 'dart:async';

import 'package:flutter/material.dart';

import 'mascot_moves.dart';
import 'mascot_painter.dart';

export 'mascot_moves.dart' show MascotMood;

/// Decoration only: the words beside it always say the same thing. It holds
/// still when the phone asks for less motion.
class TekkoMascot extends StatefulWidget {
  const TekkoMascot({
    super.key,
    required this.height,
    this.mood = MascotMood.ready,
  });

  final double height;
  final MascotMood mood;

  @override
  State<TekkoMascot> createState() => _TekkoMascotState();
}

class _TekkoMascotState extends State<TekkoMascot>
    with SingleTickerProviderStateMixin {
  /// The quiet between one act and the next.
  static const _rest = Duration(milliseconds: 1400);

  late final _progress = AnimationController(vsync: this)
    ..addStatusListener(_restAfter);
  Timer? _timer;
  MascotAct _act = MascotAct.blink;
  int _turn = 0;
  bool? _isStill;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isStill = MediaQuery.disableAnimationsOf(context);
    if (isStill == _isStill) return;
    _isStill = isStill;
    if (isStill) {
      _timer?.cancel();
      _progress.reset();
    } else {
      _perform(widget.mood.greeting);
    }
  }

  @override
  void didUpdateWidget(TekkoMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood == widget.mood) return;
    _turn = 0;
    _perform(widget.mood.greeting);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _progress.dispose();
    super.dispose();
  }

  void _perform(MascotAct act) {
    if (_isStill ?? true) return;
    _timer?.cancel();
    setState(() => _act = act);
    _progress
      ..duration = act.length
      ..forward(from: 0);
  }

  void _restAfter(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _timer = Timer(_rest, () {
      final routine = widget.mood.routine;
      _perform(routine[_turn++ % routine.length]);
    });
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GestureDetector(
      onTap: () => _perform(widget.mood.greeting),
      // Its own layer, so a moving hand does not repaint the page around it.
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(widget.height * MascotPainter.aspect, widget.height),
          painter: MascotPainter(
            mood: widget.mood,
            act: _act,
            progress: _progress,
          ),
        ),
      ),
    ),
  );
}
