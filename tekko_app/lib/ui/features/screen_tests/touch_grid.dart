// Tracks which parts of the screen have been touched.

import 'dart:ui';

import 'package:flutter/foundation.dart';

class TouchGrid extends ChangeNotifier {
  TouchGrid({required this.columns, required this.rows})
    : _touched = List.filled(columns * rows, false);

  /// Picks a cell size close to a fingertip and fits whole cells to the screen.
  factory TouchGrid.forSize(Size size) => TouchGrid(
    columns: (size.width / _targetCell).round().clamp(1, 40),
    rows: (size.height / _targetCell).round().clamp(1, 80),
  );

  static const _targetCell = 40.0;

  final int columns;
  final int rows;
  final List<bool> _touched;
  int _touchedCount = 0;

  int get total => _touched.length;
  int get missed => total - _touchedCount;
  bool get isComplete => missed == 0;
  bool isTouched(int column, int row) => _touched[row * columns + column];

  /// Marks every cell between two contact points, because a fast swipe reports
  /// points further apart than one cell.
  void touchLine(Offset from, Offset to, Size size) {
    final cellWidth = size.width / columns;
    final cellHeight = size.height / rows;
    final shortest = cellWidth < cellHeight ? cellWidth : cellHeight;
    final steps = ((to - from).distance / (shortest / 2)).ceil().clamp(1, 500);
    var changed = false;
    for (var i = 0; i <= steps; i++) {
      final point = Offset.lerp(from, to, i / steps)!;
      final column = (point.dx / cellWidth).floor().clamp(0, columns - 1);
      final row = (point.dy / cellHeight).floor().clamp(0, rows - 1);
      final index = row * columns + column;
      if (!_touched[index]) {
        _touched[index] = true;
        _touchedCount++;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }
}
