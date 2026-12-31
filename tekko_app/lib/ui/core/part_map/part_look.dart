// How a part is drawn: its verdict, or why it has none.

import 'dart:ui';

import '../../../domain/models/device_check.dart';
import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/test_result.dart';
import '../tekko_theme.dart';

enum PartLook {
  passed('Pass'),
  failed('Fail'),
  skipped('Skipped'),
  toDo('To do'),

  /// The part a guided check opens next.
  next('Next'),

  /// Outside a basic check. It can still be tested.
  extra('Not in basic'),

  /// The part a test screen or the report points at.
  highlighted(''),

  /// Drawn for shape only.
  plain('');

  const PartLook(this.word);

  /// Written beside the part, so colour is never the only signal.
  final String word;

  static PartLook of(DeviceCheck check, HardwareTest test) =>
      switch (check.results[test]?.outcome) {
        TestOutcome.passed => passed,
        TestOutcome.failed => failed,
        TestOutcome.skipped => skipped,
        null =>
          check.next == test
              ? next
              : check.planned.contains(test)
              ? toDo
              : extra,
      };

  Color color(TekkoColors colors) => switch (this) {
    passed => colors.pass,
    failed => colors.fail,
    next || highlighted => colors.accent,
    toDo || skipped || extra => colors.inkMuted,
    plain => colors.outline,
  };
}
