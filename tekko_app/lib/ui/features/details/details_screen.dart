// Everything the phone says about its own hardware, one tab per part.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/device_summary.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/widgets.dart';
import 'details_view_model.dart';

class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> with OwnsListenables {
  late final DetailsViewModel _model = own(
    DetailsViewModel(
      AppScope.of(context).platform,
      device: AppScope.of(context).checks.device,
    ),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_model.start());
  }

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => DefaultTabController(
      length: DetailTab.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Phone details'),
          actions: [
            IconButton(
              onPressed: _model.sections.isEmpty ? null : _model.share,
              tooltip: 'Share details',
              icon: const Icon(Icons.share_rounded),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [for (final tab in DetailTab.values) Tab(text: tab.label)],
          ),
        ),
        body: TabBarView(
          children: [
            for (final tab in DetailTab.values)
              PageBody(
                key: PageStorageKey(tab),
                children: [
                  if (_model.problem case final problem?) ...[
                    const SizedBox(height: Space.m),
                    Notice(message: problem),
                  ],
                  for (final section in _model.sections)
                    if (section.tab == tab) ...[
                      SectionTitle(section.title),
                      ReadingPanel(
                        children: [
                          for (final (label, value) in section.rows)
                            ReadingRow(label: label, value: value),
                        ],
                      ),
                    ],
                ],
              ),
          ],
        ),
      ),
    ),
  );
}
