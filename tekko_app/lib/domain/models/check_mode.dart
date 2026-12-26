// How much of the phone a check covers.

import '../diagnostics/diagnostics_config.dart';
import 'hardware_test.dart';

enum CheckMode {
  basic('Basic check'),
  full('Full check'),
  manual('Manual check');

  const CheckMode(this.label);

  final String label;

  /// The tests this check asks for, in the order a guided check runs them.
  List<HardwareTest> get tests => switch (this) {
    CheckMode.basic => DiagnosticsConfig.basicTests,
    CheckMode.full || CheckMode.manual => HardwareTest.values,
  };

  /// A manual check has no set order: the technician picks parts.
  bool get isGuided => this != CheckMode.manual;
}
