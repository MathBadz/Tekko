// Benchmark results and how they become scores.

import 'dart:math' as math;

import 'benchmark_config.dart';
import 'statistics.dart';

enum BenchmarkCategory {
  singleCore('Single core', 'Everyday responsiveness', 0.25),
  multiCore('All cores', 'Heavy work across the whole processor', 0.25),
  memory('Memory', 'Copy speed and access delay', 0.15),
  storage('Storage', 'Uncached reads and committed writes', 0.20),
  rendering('Rendering', 'Time to draw a demanding 2D scene', 0.15);

  const BenchmarkCategory(this.label, this.summary, this.weight);

  final String label;
  final String summary;
  final double weight;
}

class MetricReading {
  const MetricReading({
    required this.label,
    required this.value,
    required this.unit,
    required this.score,
    this.variation = 0,
  });

  factory MetricReading.fromSamples({
    required String label,
    required List<double> samples,
    required String unit,
    required double reference,
    bool lowerIsBetter = false,
  }) {
    final value = median(samples);
    final ratio = lowerIsBetter ? reference / value : value / reference;
    return MetricReading(
      label: label,
      value: value,
      unit: unit,
      score: ratio * BenchmarkConfig.referenceScore,
      variation: variationPercent(samples),
    );
  }

  factory MetricReading.fromJson(Map<String, Object?> json) => MetricReading(
    label: json['label']! as String,
    value: (json['value']! as num).toDouble(),
    unit: json['unit']! as String,
    score: (json['score']! as num).toDouble(),
    variation: (json['variation'] as num? ?? 0).toDouble(),
  );

  final String label;
  final double value;
  final String unit;
  final double score;
  final double variation;

  bool get isUnsteady => variation > BenchmarkConfig.unsteadyVariationPercent;

  Map<String, Object?> toJson() => {
    'label': label,
    'value': value,
    'unit': unit,
    'score': score,
    'variation': variation,
  };
}

class BenchmarkReport {
  const BenchmarkReport({
    required this.version,
    required this.recordedAt,
    required this.readings,
    this.warnings = const [],
  });

  factory BenchmarkReport.fromJson(Map<String, Object?> json) {
    final categories = BenchmarkCategory.values.asNameMap();
    return BenchmarkReport(
      version: json['version']! as int,
      recordedAt: DateTime.parse(json['recordedAt']! as String),
      readings: {
        for (final entry in (json['readings']! as Map).entries)
          if (categories[entry.key] case final category?)
            category: [
              for (final reading in entry.value as List)
                MetricReading.fromJson((reading as Map).cast()),
            ],
      },
      warnings: (json['warnings'] as List? ?? const []).cast<String>(),
    );
  }

  final int version;
  final DateTime recordedAt;
  final Map<BenchmarkCategory, List<MetricReading>> readings;
  final List<String> warnings;

  /// Geometric mean, so no single metric can dominate its category.
  int? categoryScore(BenchmarkCategory category) {
    final metrics = readings[category];
    if (metrics == null || metrics.isEmpty) return null;
    return geometricMean(metrics.map((metric) => metric.score)).round();
  }

  /// Null unless every category ran; a partial total would mislead.
  int? get overallScore {
    var total = 0.0;
    for (final category in BenchmarkCategory.values) {
      final score = categoryScore(category);
      if (score == null || score <= 0) return null;
      total += math.log(score) * category.weight;
    }
    return math.exp(total).round();
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'recordedAt': recordedAt.toIso8601String(),
    'readings': {
      for (final entry in readings.entries)
        entry.key.name: [for (final r in entry.value) r.toJson()],
    },
    'warnings': warnings,
  };
}

class SustainedReport {
  const SustainedReport({required this.recordedAt, required this.loops});

  factory SustainedReport.fromJson(Map<String, Object?> json) =>
      SustainedReport(
        recordedAt: DateTime.parse(json['recordedAt']! as String),
        loops: [
          for (final loop in json['loops']! as List) (loop as num).toDouble(),
        ],
      );

  final DateTime recordedAt;

  /// Work completed in each loop, in runs per second.
  final List<double> loops;

  /// Worst loop as a percentage of the best loop.
  double? get stabilityPercent => loops.length < 2
      ? null
      : loops.reduce(math.min) / loops.reduce(math.max) * 100;

  Duration get length => BenchmarkConfig.sustainedLoop * loops.length;

  Map<String, Object?> toJson() => {
    'recordedAt': recordedAt.toIso8601String(),
    'loops': loops,
  };
}
