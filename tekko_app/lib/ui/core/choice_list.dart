// Rows a person can choose from, grouped on a card.

import 'package:flutter/material.dart';

import 'tekko_theme.dart';

/// Related rows on one card.
class ChoiceGroup extends StatelessWidget {
  const ChoiceGroup(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    borderRadius: Space.cardRadius,
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const Divider(),
          child,
        ],
      ],
    ),
  );
}

/// One thing that can be done, greyed out when there is nothing to do it to.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    enabled: onTap != null,
    onTap: onTap,
    leading: Icon(icon),
    title: Text(title, style: context.type.titleSmall),
    subtitle: Text(detail, style: context.type.bodySmall),
  );
}
