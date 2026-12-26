// The icon for each benchmark category.

import 'package:flutter/material.dart';

import '../../domain/benchmark/benchmark_report.dart';

extension BenchmarkCategoryIcon on BenchmarkCategory {
  IconData get icon => switch (this) {
    BenchmarkCategory.singleCore => Icons.memory_rounded,
    BenchmarkCategory.multiCore => Icons.grid_view_rounded,
    BenchmarkCategory.memory => Icons.developer_board_rounded,
    BenchmarkCategory.storage => Icons.storage_rounded,
    BenchmarkCategory.rendering => Icons.view_in_ar_rounded,
  };
}
