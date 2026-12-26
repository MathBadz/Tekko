// The icon for each hardware test and benchmark category.

import 'package:flutter/material.dart';

import '../../domain/benchmark/benchmark_report.dart';
import '../../domain/models/hardware_test.dart';

extension HardwareTestIcon on HardwareTest {
  IconData get icon => switch (this) {
    HardwareTest.pixels => Icons.palette_rounded,
    HardwareTest.touch => Icons.touch_app_rounded,
    HardwareTest.multiTouch => Icons.pinch_rounded,
    HardwareTest.refreshRate => Icons.autorenew_rounded,
    HardwareTest.speakers => Icons.volume_up_rounded,
    HardwareTest.earpiece => Icons.phone_in_talk_rounded,
    HardwareTest.microphone => Icons.mic_rounded,
    HardwareTest.audioLoop => Icons.repeat_rounded,
    HardwareTest.vibration => Icons.vibration_rounded,
    HardwareTest.wifi => Icons.wifi_rounded,
    HardwareTest.bluetooth => Icons.bluetooth_rounded,
    HardwareTest.ram => Icons.developer_board_rounded,
    HardwareTest.storage => Icons.storage_rounded,
    HardwareTest.battery => Icons.battery_charging_full_rounded,
  };
}

extension BenchmarkCategoryIcon on BenchmarkCategory {
  IconData get icon => switch (this) {
    BenchmarkCategory.singleCore => Icons.memory_rounded,
    BenchmarkCategory.multiCore => Icons.grid_view_rounded,
    BenchmarkCategory.memory => Icons.developer_board_rounded,
    BenchmarkCategory.storage => Icons.storage_rounded,
    BenchmarkCategory.rendering => Icons.view_in_ar_rounded,
  };
}
