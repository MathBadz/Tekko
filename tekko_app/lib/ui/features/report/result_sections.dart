// The verdicts of a report: faults first, then skipped, passed, and untested.

import 'package:flutter/material.dart';

import '../../../domain/models/check_mode.dart';
import '../../../domain/models/device_check.dart';
import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/test_result.dart';
import '../../core/part_map/part_close_up.dart';
import '../../core/part_map/part_look.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';

/// Faults stand alone at the top, so passing tests never bury them.
List<Widget> resultSections(BuildContext context, DeviceCheck check) {
  List<TestResult> withOutcome(TestOutcome outcome) => [
    for (final test in HardwareTest.values)
      if (check.results[test] case final result?)
        if (result.outcome == outcome) result,
  ];
  final skipped = withOutcome(TestOutcome.skipped);
  final passed = withOutcome(TestOutcome.passed);
  final untested = [
    for (final test in HardwareTest.values)
      if (!check.results.containsKey(test)) test,
  ];
  final planned = untested.where(check.planned.contains).toList();
  final extra = untested.where((test) => !check.planned.contains(test));
  String names(Iterable<HardwareTest> tests) =>
      tests.map((test) => test.label).join(', ');

  final failed = withOutcome(TestOutcome.failed);
  int inGroup(TestGroup group, List<TestResult> results) =>
      results.where((result) => result.test.group == group).length;

  return [
    for (final result in failed)
      Padding(
        padding: const EdgeInsets.only(top: Space.m),
        child: _FaultCard(result),
      ),
    if (skipped.isNotEmpty) ...[
      const SectionTitle('Skipped'),
      _Card(children: [for (final result in skipped) _ResultRow(result)]),
    ],
    if (passed.isNotEmpty) ...[
      SectionTitle('${passed.length} passed'),
      _Card(
        children: [
          for (final group in TestGroup.values)
            if (passed.any((result) => result.test.group == group))
              _PassedGroup(
                group: group,
                results: [
                  for (final result in passed)
                    if (result.test.group == group) result,
                ],
                faults: inGroup(group, failed),
                skipped: inGroup(group, skipped),
                // Only what this check asks for is still to do.
                left: planned.where((test) => test.group == group).length,
              ),
        ],
      ),
    ],
    if (planned.isNotEmpty) ...[
      const SectionTitle('Not tested'),
      _Card(
        children: [
          for (final group in TestGroup.values)
            if (planned.any((test) => test.group == group))
              _Waiting(
                group.label,
                names(planned.where((test) => test.group == group)),
              ),
        ],
      ),
    ],
    if (extra.isNotEmpty) ...[
      SectionTitle(
        check.mode == CheckMode.basic ? 'Not in the basic check' : 'Not tested',
      ),
      Text(names(extra), style: context.type.bodyMedium),
    ],
  ];
}

class _Waiting extends StatelessWidget {
  const _Waiting(this.group, this.names);

  final String group;
  final String names;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 10),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(group, style: context.type.titleSmall),
            Text(names, style: context.type.bodyMedium),
          ],
        ),
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    borderRadius: Space.cardRadius,
    clipBehavior: Clip.antiAlias,
    child: Column(children: children),
  );
}

/// A failed test, with the part it is about marked on the phone.
class _FaultCard extends StatelessWidget {
  const _FaultCard(this.result);

  static const _drawingHeight = 128.0;
  static const _borderWidth = 1.5;

  final TestResult result;

  @override
  Widget build(BuildContext context) {
    final test = result.test;
    return MergeSemantics(
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: Space.cardRadius,
          border: Border.all(color: context.colors.fail, width: _borderWidth),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _drawingHeight,
              child: PartCloseUp(test, look: PartLook.failed),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(test.label, style: context.type.titleLarge),
                      ),
                      VerdictWord(
                        outcome: result.outcome,
                        text: result.outcome.label,
                      ),
                    ],
                  ),
                  Text(test.summary, style: context.type.bodyMedium),
                  _Measurements(result),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What became of a group's tests; opens to each passed one and its readings.
class _PassedGroup extends StatelessWidget {
  const _PassedGroup({
    required this.group,
    required this.results,
    required this.faults,
    required this.skipped,
    required this.left,
  });

  static const _between = '  ·  ';

  final TestGroup group;
  final List<TestResult> results;
  final int faults;
  final int skipped;
  final int left;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    shape: const Border(),
    showTrailingIcon: false,
    title: SizedBox(
      width: double.infinity,
      // The count drops under the name when both do not fit on one line.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Space.s,
        children: [
          Text(group.label, style: context.type.titleMedium),
          _tally(context),
        ],
      ),
    ),
    children: [for (final result in results) _ResultRow(result)],
  );

  Widget _tally(BuildContext context) {
    final colors = context.colors;
    final style = context.type.bodySmall;
    if (results.length == HardwareTest.inGroup(group).length) {
      return Text(
        'All ${results.length} passed',
        style: style?.copyWith(color: colors.pass),
      );
    }
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: '${results.length} passed'),
          if (faults > 0)
            TextSpan(
              text: '$_between${DeviceCheck.faultCount(faults)}',
              style: TextStyle(color: colors.fail),
            ),
          if (skipped > 0) TextSpan(text: '$_between$skipped skipped'),
          if (left > 0) TextSpan(text: '$_between$left left'),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow(this.result);

  final TestResult result;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(result.test.label, style: context.type.bodyLarge),
              ),
              const SizedBox(width: Space.s),
              VerdictWord(outcome: result.outcome, text: result.outcome.label),
            ],
          ),
          _Measurements(result),
        ],
      ),
    ),
  );
}

class _Measurements extends StatelessWidget {
  const _Measurements(this.result);

  final TestResult result;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final reading in result.measurements.entries)
        Padding(
          padding: const EdgeInsets.only(top: Space.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(reading.key, style: context.type.bodyMedium),
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  reading.value,
                  textAlign: TextAlign.end,
                  style: context.figures.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
