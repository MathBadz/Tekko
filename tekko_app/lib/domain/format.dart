// Wording for sizes. Phone makers count in thousands, so these do too.

String formatBytes(int bytes) => bytes >= 1e9
    ? '${(bytes / 1e9).toStringAsFixed(1)} GB'
    : '${(bytes / 1e6).round()} MB';
