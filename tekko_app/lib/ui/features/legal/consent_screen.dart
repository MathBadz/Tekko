// Shown until the current terms are agreed to.

import 'package:flutter/material.dart';

import '../../../domain/legal/privacy_policy.dart';
import '../../../domain/legal/terms_of_use.dart';
import '../../core/app_scope.dart';
import '../../core/choice_list.dart';
import '../../core/tekko_mascot.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import 'legal_screen.dart';

class ConsentScreen extends StatelessWidget {
  const ConsentScreen({super.key});

  static const _mascotHeight = 172.0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: PageBody(
        children: [
          const SizedBox(height: Space.l),
          const TekkoMascot(height: _mascotHeight),
          const SizedBox(height: Space.m),
          Semantics(
            header: true,
            child: Text('Before you start', style: context.type.headlineMedium),
          ),
          const SizedBox(height: Space.s),
          Text(
            'No accounts, no ads, no tracking. Your checks stay on this '
            'phone unless you share them.',
            style: context.type.bodyLarge,
          ),
          const SizedBox(height: Space.s),
          Text(
            'Test only phones you have permission to test, and treat the '
            'results as a guide.',
            style: context.type.bodyLarge,
          ),
          const SizedBox(height: Space.l),
          ChoiceGroup([
            ChoiceRow(
              icon: Icons.handshake_outlined,
              title: termsOfUse.title,
              detail: 'What you agree to',
              onTap: () => LegalScreen.open(context, termsOfUse),
            ),
            ChoiceRow(
              icon: Icons.shield_outlined,
              title: privacyPolicy.title,
              detail: 'What Tekko reads and keeps',
              onTap: () => LegalScreen.open(context, privacyPolicy),
            ),
          ]),
        ],
      ),
    ),
    bottomNavigationBar: BottomActions(
      // As wide as the main button on every other screen.
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: AppScope.of(context).settings.acceptTerms,
          child: const Text('I agree'),
        ),
      ),
    ),
  );
}
