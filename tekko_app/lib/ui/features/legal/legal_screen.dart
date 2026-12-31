// One legal text, readable without a connection.

import 'package:flutter/material.dart';

import '../../../domain/legal/legal_document.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen(this.document, {super.key});

  final LegalDocument document;

  static void open(BuildContext context, LegalDocument document) =>
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => LegalScreen(document)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(document.title)),
    body: PageBody(
      children: [
        Text(
          'Last updated ${LegalConfig.updated}',
          style: context.type.bodySmall,
        ),
        for (final section in document.sections) ...[
          SectionTitle(section.heading),
          for (final paragraph in section.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: Text(paragraph, style: context.type.bodyLarge),
            ),
        ],
      ],
    ),
  );
}
