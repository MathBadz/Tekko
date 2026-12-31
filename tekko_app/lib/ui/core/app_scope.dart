// Gives screens access to the services created at start-up.

import 'package:flutter/widgets.dart';

import '../../data/repositories/check_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/services/compute_benchmark.dart';
import '../../data/services/latency_service.dart';
import '../../data/services/memory_check.dart';
import '../../data/services/platform_service.dart';
import '../../data/services/storage_benchmark.dart';
import '../../data/services/storage_check.dart';

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.platform,
    required this.checks,
    required this.settings,
    this.latency = const LatencyService(),
    this.compute = const ComputeBenchmark(),
    this.storage = const StorageBenchmark(),
    this.memoryCheck = const MemoryCheck(),
    this.storageCheck = const StorageCheck(),
    required super.child,
  });

  final PlatformService platform;
  final CheckRepository checks;
  final SettingsRepository settings;
  final LatencyService latency;
  final ComputeBenchmark compute;
  final StorageBenchmark storage;
  final MemoryCheck memoryCheck;
  final StorageCheck storageCheck;

  static AppScope of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!;

  // Services never change while the app runs.
  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
