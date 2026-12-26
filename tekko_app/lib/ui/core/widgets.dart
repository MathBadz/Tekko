// Small shared widgets: icon tiles, readings, notices, and page layout.

import 'package:flutter/material.dart';

import '../../domain/models/test_result.dart';
import 'tekko_theme.dart';

/// An icon on a square tile that turns green or red with the verdict.
/// Colour is never the only signal: show the verdict word beside it.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.outcome, this.size = 44});

  final IconData icon;
  final TestOutcome? outcome;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (fill, ink) = switch (outcome) {
      TestOutcome.passed => (colors.pass, colors.surface),
      TestOutcome.failed => (colors.fail, colors.surface),
      TestOutcome.skipped || null => (colors.mat, TekkoColors.accent),
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Icon(icon, size: size * 0.55, color: ink),
    );
  }
}

/// A verdict as a word, in the verdict's colour.
class VerdictWord extends StatelessWidget {
  const VerdictWord({super.key, required this.outcome, required this.text});

  final TestOutcome? outcome;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Text(
      text,
      style: context.type.labelMedium?.copyWith(
        color: switch (outcome) {
          TestOutcome.passed => colors.pass,
          TestOutcome.failed => colors.fail,
          TestOutcome.skipped || null => colors.inkMuted,
        },
      ),
    );
  }
}

/// A label and its measured value on one line.
class ReadingRow extends StatelessWidget {
  const ReadingRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  static const unavailable = 'Not available';

  final String label;

  /// Null means the phone does not provide this reading.
  final String? value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final isMissing = value == null;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(child: Text(label, style: context.type.bodyMedium)),
            const SizedBox(width: Space.m),
            Flexible(
              child: Text(
                value ?? unavailable,
                textAlign: TextAlign.end,
                style: context.type.labelMedium?.copyWith(
                  color: isMissing ? context.colors.inkMuted : valueColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rows separated by hairlines on a plain surface.
class ReadingPanel extends StatelessWidget {
  const ReadingPanel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.m,
        vertical: Space.xs,
      ),
      child: Column(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const Divider(),
            child,
          ],
        ],
      ),
    ),
  );
}

/// Explains a problem and, when there is one, offers the way out.
class Notice extends StatelessWidget {
  const Notice({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Space.m),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colors.link, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: context.colors.link),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: context.type.bodyLarge),
                if (actionLabel != null)
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Scrolling page body with consistent margins, centred on wide screens.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: Space.maxContentWidth),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, Space.s, 20, Space.l),
        children: children,
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.l, bottom: Space.s),
    child: Semantics(
      header: true,
      child: Text(text, style: context.type.titleLarge),
    ),
  );
}
