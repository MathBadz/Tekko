// Root widget: loads device facts and saved data, then shows the home screen,
// or the terms until they are agreed to.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/repositories/check_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/compute_benchmark.dart';
import 'data/services/latency_service.dart';
import 'data/services/memory_check.dart';
import 'data/services/platform_service.dart';
import 'data/services/storage_check.dart';
import 'domain/models/app_settings.dart';
import 'ui/core/app_scope.dart';
import 'ui/core/tekko_theme.dart';
import 'ui/core/widgets.dart';
import 'ui/features/home/home_screen.dart';
import 'ui/features/legal/consent_screen.dart';

class TekkoApp extends StatefulWidget {
  const TekkoApp({
    super.key,
    this.platform = const PlatformService(),
    this.latency = const LatencyService(),
    this.memoryCheck = const MemoryCheck(),
    this.storageCheck = const StorageCheck(),
    this.compute = const ComputeBenchmark(),
  });

  final PlatformService platform;
  final LatencyService latency;
  final MemoryCheck memoryCheck;
  final StorageCheck storageCheck;
  final ComputeBenchmark compute;

  @override
  State<TekkoApp> createState() => _TekkoAppState();
}

class _TekkoAppState extends State<TekkoApp> {
  late final Future<(CheckRepository, SettingsRepository)> _saved = _load();

  Future<(CheckRepository, SettingsRepository)> _load() async {
    final device = await widget.platform.deviceInfo();
    final checks = CheckRepository(device: device);
    final settings = SettingsRepository(directory: device.filesDirectory);
    await checks.load();
    await settings.load();
    return (checks, settings);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _saved,
    builder: (context, snapshot) {
      final saved = snapshot.data;
      if (saved == null) return _app(_StartUp(error: snapshot.error));
      final (checks, settings) = saved;
      // Above the navigator so every pushed screen can reach it.
      return AppScope(
        platform: widget.platform,
        checks: checks,
        settings: settings,
        latency: widget.latency,
        memoryCheck: widget.memoryCheck,
        storageCheck: widget.storageCheck,
        compute: widget.compute,
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => _app(
            settings.hasAgreed ? const HomeScreen() : const ConsentScreen(),
            settings.settings.theme,
          ),
        ),
      );
    },
  );

  Widget _app(Widget home, [ThemeChoice theme = ThemeChoice.system]) =>
      MaterialApp(
        title: 'Tekko',
        debugShowCheckedModeBanner: false,
        theme: TekkoTheme.light(),
        darkTheme: TekkoTheme.dark(),
        themeMode: switch (theme) {
          ThemeChoice.system => ThemeMode.system,
          ThemeChoice.light => ThemeMode.light,
          ThemeChoice.dark => ThemeMode.dark,
        },
        builder: (context, child) => _SystemBars(child: child!),
        home: home,
      );
}

/// Keeps the status and navigation icons readable on whichever theme is shown,
/// which may not be the one the phone is set to.
class _SystemBars extends StatelessWidget {
  const _SystemBars({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final icons = Theme.of(context).brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        // iPhone names the background instead of the icons.
        statusBarBrightness: Theme.of(context).brightness,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: icons,
      ),
      child: child,
    );
  }
}

class _StartUp extends StatelessWidget {
  const _StartUp({this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: error == null
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Notice(
                  message:
                      'Tekko could not read this phone. Close the app and '
                      'open it again.\n\n$error',
                ),
              ),
            ),
          ),
  );
}
