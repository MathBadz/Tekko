// The first choice: a basic check, a full one, or parts picked by hand.

import 'package:flutter/material.dart';

import '../../../domain/models/check_mode.dart';
import '../../core/part_map/part_close_up.dart';
import '../../core/tekko_theme.dart';

class ModeChooser extends StatelessWidget {
  const ModeChooser({
    super.key,
    required this.onChoose,
    required this.onKeep,
    this.current,
  });

  static const _drawingHeight = 200.0;

  final void Function(CheckMode mode) onChoose;

  /// Leaves the mode as it was. Offered when [current] is set.
  final VoidCallback onKeep;
  final CheckMode? current;

  String _detail(CheckMode mode) => switch (mode) {
    CheckMode.basic =>
      '${mode.tests.length} tests: screen, sound, cameras, buttons, '
          'charging, battery',
    CheckMode.full => 'All ${mode.tests.length} tests, one after another',
    CheckMode.manual => 'Tap a part of the phone to test it',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: _drawingHeight, child: PhoneOutline()),
      const SizedBox(height: Space.m),
      Semantics(
        header: true,
        child: Text(
          'What do you want to check?',
          style: context.type.titleLarge,
        ),
      ),
      const SizedBox(height: Space.s),
      for (final mode in CheckMode.values)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: _Choice(
            title: mode.label,
            detail: _detail(mode),
            onTap: () => onChoose(mode),
          ),
        ),
      if (current case final mode?)
        TextButton(onPressed: onKeep, child: Text('Keep ${mode.label}')),
    ],
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    borderRadius: Space.cardRadius,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.type.titleMedium),
                  Text(detail, style: context.type.bodyMedium),
                ],
              ),
            ),
            const SizedBox(width: Space.s),
            Icon(Icons.chevron_right_rounded, color: context.colors.inkMuted),
          ],
        ),
      ),
    ),
  );
}
