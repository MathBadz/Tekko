// Statistics, scoring, and workload correctness.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/domain/benchmark/benchmark_config.dart';
import 'package:tekko_app/domain/benchmark/benchmark_report.dart';
import 'package:tekko_app/domain/benchmark/cpu_workloads.dart';
import 'package:tekko_app/domain/benchmark/memory_workloads.dart';
import 'package:tekko_app/domain/benchmark/rendering_score.dart';
import 'package:tekko_app/domain/benchmark/sha256.dart';
import 'package:tekko_app/domain/benchmark/statistics.dart';

String _hex(List<int> words) =>
    words.map((w) => w.toRadixString(16).padLeft(8, '0')).join();

MetricReading _metric(double score) =>
    MetricReading(label: 'm', value: 1, unit: 'x', score: score);

void main() {
  group('statistics', () {
    test('median handles odd and even counts', () {
      expect(median([3, 1, 2]), 2);
      expect(median([4, 1, 2, 3]), 2.5);
    });

    test('percentile uses the nearest rank', () {
      final values = [for (var i = 1; i <= 10; i++) i.toDouble()];
      expect(percentile(values, 0.9), 9);
      expect(percentile(values, 1), 10);
    });

    test('geometric mean rejects zero', () {
      expect(geometricMean([1, 100]), closeTo(10, 1e-9));
      expect(() => geometricMean([0, 5]), throwsArgumentError);
    });

    test('variation is zero for identical samples', () {
      expect(variationPercent([5, 5, 5]), 0);
      expect(variationPercent([90, 100, 110]), closeTo(10, 1e-9));
    });
  });

  group('workloads', () {
    test('SHA-256 matches the published test vectors', () {
      expect(
        _hex(sha256(ascii.encode('abc'))),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        _hex(sha256(Uint8List(0))),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
    });

    for (final workload in CpuWorkload.values) {
      test('${workload.label} gives its published checksum every time', () {
        expect(workload.runOnce(), BenchmarkConfig.checksums[workload]);
        expect(workload.runOnce(), BenchmarkConfig.checksums[workload]);
      });
    }

    test('pointer chase visits every slot before repeating', () {
      final chase = PointerChase(64 * 1024);
      for (var hops = 1; hops < chase.chainLength; hops++) {
        expect(chase.run(hops), isNot(0));
      }
      expect(chase.run(chase.chainLength), 0);
    });
  });

  group('scoring', () {
    test('double the speed gives double the score', () {
      final reading = MetricReading.fromSamples(
        label: 'm',
        samples: [20],
        unit: 'x',
        reference: 10,
      );
      expect(reading.score, 2000);
    });

    test('half the delay gives double the score', () {
      final reading = MetricReading.fromSamples(
        label: 'm',
        samples: [5],
        unit: 'x',
        reference: 10,
        lowerIsBetter: true,
      );
      expect(reading.score, 2000);
    });

    test('category weights add up to one', () {
      final sum = BenchmarkCategory.values.fold(
        0.0,
        (sum, c) => sum + c.weight,
      );
      expect(sum, closeTo(1, 1e-9));
    });

    test('there is no overall score when a category is missing', () {
      final report = BenchmarkReport(
        version: 1,
        recordedAt: DateTime(2026),
        readings: {
          BenchmarkCategory.memory: [_metric(500)],
        },
      );
      expect(report.categoryScore(BenchmarkCategory.memory), 500);
      expect(report.overallScore, isNull);
    });

    test('a uniform phone scores the same overall', () {
      final report = BenchmarkReport(
        version: 1,
        recordedAt: DateTime(2026),
        readings: {
          for (final c in BenchmarkCategory.values) c: [_metric(700)],
        },
      );
      expect(report.overallScore, 700);
      expect(
        BenchmarkReport.fromJson(
          (jsonDecode(jsonEncode(report.toJson())) as Map).cast(),
        ).overallScore,
        700,
      );
    });

    test('rendering scores slow frames, not the average', () {
      final smooth = scoreRendering(List.filled(100, 4));
      final stuttering = scoreRendering([
        for (var i = 0; i < 100; i++) i % 5 == 0 ? 20 : 4,
      ]);
      expect(smooth.value, 4);
      expect(stuttering.value, 20);
    });

    test('stability is the worst loop over the best', () {
      final report = SustainedReport(
        recordedAt: DateTime(2026),
        loops: [100, 90, 70, 75],
      );
      expect(report.stabilityPercent, closeTo(70, 1e-9));
    });
  });
}
