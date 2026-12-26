// Guards the drawing: every test has one place, and no two names collide.

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/ui/core/part_map/part_layout.dart';

void main() {
  test('every test has exactly one part on the phone', () {
    expect(
      [for (final spot in PartSpot.all) spot.test]
        ..sort((a, b) => a.index.compareTo(b.index)),
      HardwareTest.values,
    );
  });

  test('names on the same face never overlap or leave the drawing', () {
    for (final face in PhoneFace.values) {
      final spots = face.spots;
      for (final (index, spot) in spots.indexed) {
        final name = spot.labelBounds;
        expect(
          (PartSpot.drawing.height - name.bottom) >= 0 && name.top >= 0,
          isTrue,
          reason: spot.name,
        );
        for (final other in spots.skip(index + 1)) {
          expect(
            name.overlaps(other.labelBounds),
            isFalse,
            reason: '${spot.name} and ${other.name}',
          );
        }
      }
    }
  });
}
