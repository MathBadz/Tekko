// The choices about the app itself: theme, reports, saved checks, help, and
// the legal texts.

import 'package:flutter/material.dart';

import '../../../domain/legal/privacy_policy.dart';
import '../../../domain/legal/tekko_licence.dart';
import '../../../domain/legal/terms_of_use.dart';
import '../../../domain/models/app_settings.dart';
import '../../core/app_scope.dart';
import '../../core/choice_list.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import '../legal/legal_screen.dart';
import 'settings_view_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final SettingsViewModel _model;
  late final TextEditingController _shopName;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.of(context);
    _model = SettingsViewModel(
      platform: scope.platform,
      settings: scope.settings,
      checks: scope.checks,
    );
    _shopName = TextEditingController(text: _model.settings.shopName);
  }

  @override
  void dispose() {
    _shopName.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await action() case final problem?) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  Future<void> _confirmDelete() async {
    final count = _model.savedChecks;
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete past checks?'),
        content: Text(
          '$count saved ${count == 1 ? 'check' : 'checks'} will be removed '
          'from this phone for good. The current check stays.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: context.colors.fail),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (isConfirmed ?? false) _model.deletePastChecks();
  }

  void _showLicences() => showLicensePage(
    context: context,
    applicationName: 'Tekko',
    applicationVersion: _model.appVersion,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListenableBuilder(
      listenable: _model.changes,
      builder: (context, _) {
        final saved = _model.savedChecks;
        return PageBody(
          children: [
            const SectionTitle('Theme'),
            // Keeps the check mark, so the choice is not shown by shade alone.
            SegmentedButton<ThemeChoice>(
              segments: [
                for (final theme in ThemeChoice.values)
                  ButtonSegment(value: theme, label: Text(theme.label)),
              ],
              selected: {_model.settings.theme},
              onSelectionChanged: (chosen) => _model.setTheme(chosen.single),
            ),
            const SectionTitle('Reports'),
            TextField(
              controller: _shopName,
              onChanged: _model.setShopName,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Shop or technician name',
                helperText: 'Shown on shared reports',
              ),
            ),
            const SectionTitle('Past checks'),
            ChoiceGroup([
              ChoiceRow(
                icon: Icons.delete_outline_rounded,
                title: 'Delete past checks',
                detail: saved == 0 ? 'None saved' : '$saved saved',
                onTap: saved == 0 ? null : _confirmDelete,
              ),
            ]),
            const SectionTitle('Help'),
            ChoiceGroup([
              ChoiceRow(
                icon: Icons.mail_outline_rounded,
                title: 'Send feedback',
                detail: 'Opens your email app',
                onTap: () => _run(_model.sendFeedback),
              ),
              ChoiceRow(
                icon: Icons.language_rounded,
                title: 'Website',
                detail: 'Get the latest version',
                onTap: () => _run(_model.openWebsite),
              ),
            ]),
            const SectionTitle('Legal'),
            ChoiceGroup([
              ChoiceRow(
                icon: Icons.shield_outlined,
                title: privacyPolicy.title,
                detail: 'What Tekko reads and keeps',
                onTap: () => LegalScreen.open(context, privacyPolicy),
              ),
              ChoiceRow(
                icon: Icons.handshake_outlined,
                title: termsOfUse.title,
                detail: 'What you agreed to',
                onTap: () => LegalScreen.open(context, termsOfUse),
              ),
              ChoiceRow(
                icon: Icons.copyright_rounded,
                title: tekkoLicence.title,
                detail: 'What may be done with the app',
                onTap: () => LegalScreen.open(context, tekkoLicence),
              ),
              ChoiceRow(
                icon: Icons.description_outlined,
                title: 'Open-source licences',
                detail: 'Software and fonts Tekko uses',
                onTap: _showLicences,
              ),
            ]),
            const SizedBox(height: Space.l),
            Text(
              'Version ${_model.appVersion ?? ReadingRow.unavailable}',
              textAlign: TextAlign.center,
              style: context.type.bodySmall,
            ),
          ],
        );
      },
    ),
  );
}
