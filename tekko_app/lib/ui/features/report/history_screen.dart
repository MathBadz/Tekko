// Finished checks saved on this phone, newest first.

import 'package:flutter/material.dart';

import '../../../domain/report_text.dart';
import '../../core/app_scope.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import 'report_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final history = AppScope.of(context).checks.history;
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        children: [
          Semantics(
            header: true,
            child: Text('Past checks', style: context.type.headlineMedium),
          ),
          const SizedBox(height: Space.m),
          if (history.isEmpty)
            Text(
              'Nothing here yet. When you finish a check, choose "Save and start a '
              'new check" on its report. Saved checks let you compare a phone '
              'before and after a repair.',
              style: context.type.bodyLarge,
            )
          else
            for (final check in history)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  check.jobReference.isEmpty
                      ? formatDateTime(check.startedAt)
                      : check.jobReference,
                  style: context.type.titleMedium,
                ),
                subtitle: Text(
                  '${check.headline}, ${formatDateTime(check.startedAt)}'
                  '${check.mode == null ? '' : '\n${check.mode!.label}'}',
                  style: context.type.bodyMedium,
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: context.colors.inkMuted,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReportScreen(past: check),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
