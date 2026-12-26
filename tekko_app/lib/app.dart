// Root widget: loads device facts, then shows the home screen.

import 'package:flutter/material.dart';

import 'data/repositories/check_repository.dart';
import 'data/services/compute_benchmark.dart';
import 'data/services/latency_service.dart';
import 'data/services/memory_check.dart';
import 'data/services/platform_service.dart';
import 'data/services/storage_check.dart';
import 'ui/core/app_scope.dart';
import 'ui/core/tekko_theme.dart';
import 'ui/core/widgets.dart';
import 'ui/features/home/home_screen.dart';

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
  late final Future<CheckRepository> _checks = _load();

  Future<CheckRepository> _load() async {
    final checks = CheckRepository(device: await widget.platform.deviceInfo());
    await checks.load();
    return checks;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _checks,
    builder: (context, snapshot) {
      final checks = snapshot.data;
      if (checks == null) return _app(_StartUp(error: snapshot.error));
      // Above the navigator so every pushed screen can reach it.
      return AppScope(
        platform: widget.platform,
        checks: checks,
        latency: widget.latency,
        memoryCheck: widget.memoryCheck,
        storageCheck: widget.storageCheck,
        compute: widget.compute,
        child: _app(const HomeScreen()),
      );
    },
  );

  Widget _app(Widget home) => MaterialApp(
    title: 'Tekko',
    debugShowCheckedModeBanner: false,
    theme: TekkoTheme.light(),
    darkTheme: TekkoTheme.dark(),
    home: home,
  );
}

class _StartUp extends StatelessWidget {
  const _StartUp({this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.colors.mat,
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
