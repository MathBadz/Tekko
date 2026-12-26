// Sizes and intervals for the RAM test, the storage test, and the details page.

abstract final class DiagnosticsConfig {
  static const _mebibyte = 1024 * 1024;

  /// Share of the free memory the RAM test borrows. Taking more makes the
  /// system close the app.
  static const memoryShare = 0.5;
  static const memoryBlockBytes = 32 * _mebibyte;
  static const memoryMinBytes = 128 * _mebibyte;
  static const memoryMaxBytes = 2048 * _mebibyte;

  /// A 32-bit app runs out of addresses long before a phone runs out of memory.
  static const memoryMax32BitBytes = 512 * _mebibyte;

  /// Used when the phone does not say how much memory is free.
  static const memoryUnknownBytes = 256 * _mebibyte;

  static const storageBlockBytes = _mebibyte;
  static const storageChoices = [250000000, 1000000000, 4000000000];
  static const storageDefaultBytes = 1000000000;

  /// Left free so the phone stays usable while the test file exists.
  static const storageReserveBytes = 512 * _mebibyte;

  static const detailsRefresh = Duration(seconds: 2);
}
