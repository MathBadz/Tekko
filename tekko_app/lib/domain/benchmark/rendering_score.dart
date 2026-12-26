// Scores frame costs collected while a fixed scene is drawn.

import 'benchmark_config.dart';
import 'benchmark_report.dart';
import 'statistics.dart';

/// [frameCosts] are build plus raster times in milliseconds, in order. The 90th
/// percentile is used because an occasional slow frame is what people notice.
MetricReading scoreRendering(List<double> frameCosts) {
  const groups = BenchmarkConfig.renderingSamples;
  final size = frameCosts.length ~/ groups;
  if (size == 0) throw ArgumentError('Too few frames to score');
  return MetricReading.fromSamples(
    label: 'Slow-frame cost',
    samples: [
      for (var group = 0; group < groups; group++)
        percentile(
          frameCosts.sublist(group * size, (group + 1) * size),
          BenchmarkConfig.renderingPercentile,
        ),
    ],
    unit: 'ms',
    reference: BenchmarkConfig.frameCostReferenceMilliseconds,
    lowerIsBetter: true,
  );
}
