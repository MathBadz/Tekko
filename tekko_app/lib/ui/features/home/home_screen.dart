// Start page: pick what to check, then see it on the drawing of the phone.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/check_mode.dart';
import '../../../domain/models/device_check.dart';
import '../../core/app_scope.dart';
import '../../core/part_map/part_layout.dart';
import '../../core/tekko_theme.dart';
import '../report/report_screen.dart';
import 'check_overview.dart';
import 'home_header.dart';
import 'mode_chooser.dart';
import 'test_navigator.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  PhoneFace _face = PhoneFace.front;

  /// True while the technician is changing a mode already picked.
  bool _isChanging = false;

  Future<void> _choose(CheckMode mode) async {
    final checks = AppScope.of(context).checks;
    checks.setMode(mode);
    setState(() => _isChanging = false);
    if (mode.isGuided && checks.current.remaining > 0) {
      await runGuidedCheck(context);
    }
  }

  void _openReport() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const ReportScreen()));

  @override
  Widget build(BuildContext context) {
    final checks = AppScope.of(context).checks;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListenableBuilder(
      listenable: checks,
      builder: (context, _) {
        final check = checks.current;
        final mode = check.mode;
        final isChoosing = mode == null || _isChanging;
        return PopScope(
          // Back leaves the choice before it leaves the app.
          canPop: !_isChanging,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _isChanging = false);
          },
          child: AnnotatedRegion(
            value: isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Scaffold(
              body: SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: Space.maxContentWidth,
                    ),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        Space.s,
                        20,
                        Space.l,
                      ),
                      children: [
                        HomeHeader(device: checks.device),
                        const SizedBox(height: Space.m),
                        if (isChoosing)
                          ModeChooser(
                            current: _isChanging ? mode : null,
                            onChoose: _choose,
                            onKeep: () => setState(() => _isChanging = false),
                          )
                        else
                          CheckOverview(
                            check: check,
                            face: _face,
                            onFace: (face) => setState(() => _face = face),
                            onChangeMode: () =>
                                setState(() => _isChanging = true),
                          ),
                        const SizedBox(height: Space.s),
                        ToolLinks(score: check.benchmark?.overallScore),
                      ],
                    ),
                  ),
                ),
              ),
              bottomNavigationBar: isChoosing ? null : _actions(check),
            ),
          ),
        );
      },
    );
  }

  /// The one thing to do next, always in reach.
  Widget _actions(DeviceCheck check) {
    final isGuiding = (check.mode?.isGuided ?? false) && check.remaining > 0;
    final count = check.remaining;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, Space.s, 20, Space.m),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: Space.maxContentWidth - 40,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                onPressed: isGuiding
                    ? () => runGuidedCheck(context)
                    : check.results.isEmpty
                    ? null
                    : _openReport,
                child: Text(
                  !isGuiding
                      ? 'View report'
                      : check.done == 0
                      ? 'Start check, $count tests'
                      : 'Continue check, $count left',
                ),
              ),
              if (isGuiding && check.results.isNotEmpty)
                TextButton(
                  onPressed: _openReport,
                  child: const Text('View report so far'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
