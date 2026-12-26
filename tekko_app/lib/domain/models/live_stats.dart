// The figures that change from second to second.

import 'device_details.dart';
import 'device_info.dart';

class LiveStats {
  const LiveStats({
    required this.uptimeMillis,
    this.cores = const [],
    this.totalRamBytes,
    this.availableRamBytes,
    this.receivedBytes,
    this.sentBytes,
    this.thermalLevel = ThermalLevel.unknown,
  });

  factory LiveStats.fromMap(Map<Object?, Object?> map) => LiveStats(
    uptimeMillis: map['uptimeMillis'] as int? ?? 0,
    cores: [
      for (final core in map['cpuCores'] as List? ?? const [])
        CpuCore.fromMap(core as Map),
    ],
    totalRamBytes: map['totalRamBytes'] as int?,
    availableRamBytes: map['availableRamBytes'] as int?,
    receivedBytes: map['receivedBytes'] as int?,
    sentBytes: map['sentBytes'] as int?,
    thermalLevel:
        ThermalLevel.values.asNameMap()[map['thermalLevel']] ??
        ThermalLevel.unknown,
  );

  final int uptimeMillis;
  final List<CpuCore> cores;
  final int? totalRamBytes;
  final int? availableRamBytes;

  /// Counted by the whole phone since it started.
  final int? receivedBytes;
  final int? sentBytes;
  final ThermalLevel thermalLevel;

  int? get usedRamBytes {
    final total = totalRamBytes;
    final available = availableRamBytes;
    return total == null || available == null ? null : total - available;
  }

  double? get memoryUsedShare {
    final used = usedRamBytes;
    final total = totalRamBytes;
    return used == null || total == null || total <= 0 ? null : used / total;
  }

  /// Mean speed of the cores that answered.
  int? get averageKhz {
    final speeds = [for (final core in cores) ?core.currentKhz];
    return speeds.isEmpty
        ? null
        : speeds.reduce((sum, speed) => sum + speed) ~/ speeds.length;
  }
}

/// Bytes per second between two readings of a running total. Null when either
/// is missing, no time passed, or the counter started again.
double? bytesPerSecond(int? before, int? after, int milliseconds) {
  if (before == null || after == null || milliseconds <= 0) return null;
  if (after < before) return null;
  return (after - before) * 1000 / milliseconds;
}
