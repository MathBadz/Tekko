// Wording for sizes and speeds. Phone makers count in thousands, so these do
// too.

/// No processor runs below this, so a lower figure is a false reading.
const lowestRealKhz = 10000;

String formatBytes(int bytes) => bytes >= 1e9
    ? '${(bytes / 1e9).toStringAsFixed(1)} GB'
    : '${(bytes / 1e6).round()} MB';

String formatRate(double bytesPerSecond) => bytesPerSecond >= 1e6
    ? '${(bytesPerSecond / 1e6).toStringAsFixed(1)} MB/s'
    : '${(bytesPerSecond / 1e3).round()} KB/s';

/// Null when the figure is missing or cannot be true.
String? formatClock(int? khz) => switch (khz) {
  null || < lowestRealKhz => null,
  >= 1000000 => '${(khz / 1000000).toStringAsFixed(2)} GHz',
  _ => '${(khz / 1000).round()} MHz',
};
