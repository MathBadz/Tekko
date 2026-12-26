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

  return [
    for (final result in withOutcome(TestOutcome.failed))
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
              ),
        ],
      ),
    ],
    if (planned.isNotEmpty) ...[
      const SectionTitle('Not tested'),
      Text(names(planned), style: context.type.bodyLarge),
    ],
    if (extra.isNotEmpty) ...[
      SectionTitle(
        check.mode == CheckMode.basic ? 'Not in the basic check' : 'Not tested',
      ),
      Text(names(extra), style: context.type.bodyMedium),
    ],
  ];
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

  static const _drawing = Size(72, 120);

  final TestResult result;

  @override
  Widget build(BuildContext context) {
    final test = result.test;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: Space.cardRadius,
          border: Border.all(color: context.colors.fail, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox.fromSize(
                size: _drawing,
                child: PartCloseUp(
                  test,
                  look: PartLook.failed,
                  wholePhone: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(test.label, style: context.type.titleLarge),
                    Text(test.summary, style: context.type.bodyMedium),
                    const SizedBox(height: Space.s),
                    VerdictWord(
                      outcome: result.outcome,
                      text: result.outcome.label,
                    ),
                    _Measurements(result),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How many of a group passed; opens to each test and its readings.
class _PassedGroup extends StatelessWidget {
  const _PassedGroup({required this.group, required this.results});

  final TestGroup group;
  final List<TestResult> results;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    shape: const Border(),
    title: Text(group.label, style: context.type.titleMedium),
    trailing: Text(
      '${results.length} of ${HardwareTest.inGroup(group).length}',
      style: context.figures.copyWith(color: context.colors.pass),
    ),
    children: [for (final result in results) _ResultRow(result)],
  );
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
