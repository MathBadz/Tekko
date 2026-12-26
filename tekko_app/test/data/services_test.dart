// Background workers, saved checks, and view models against a fake phone.

import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:tekko_app/data/repositories/check_repository.dart';
import 'package:tekko_app/data/services/compute_benchmark.dart';
import 'package:tekko_app/data/services/isolate_worker.dart';
import 'package:tekko_app/data/services/platform_service.dart';
import 'package:tekko_app/domain/benchmark/benchmark_config.dart';
import 'package:tekko_app/domain/benchmark/cpu_workloads.dart';
import 'package:tekko_app/domain/models/hardware_test.dart';
import 'package:tekko_app/domain/models/test_result.dart';
import 'package:tekko_app/ui/features/benchmark/benchmark_view_model.dart';
import 'package:tekko_app/ui/features/sound_tests/recording_view_models.dart';

import '../support/fake_platform.dart';

void _sendThree(SendPort port) {
  for (var i = 0; i < 3; i++) {
    port.send(i);
  }
}

void _crash(SendPort port) => throw StateError('broken');

void _spin(SendPort port) {
  while (true) {}
}

void main() {
  late FakePlatform platform;

  setUp(() => platform = FakePlatform());
  tearDown(() => platform.directory.deleteSync(recursive: true));

  group('workers', () {
    test('deliver everything and then finish', () async {
      expect(await runWorker(_sendThree, CancelToken()).toList(), [0, 1, 2]);
    });

    test('report a crash instead of hanging', () {
      expect(runWorker(_crash, CancelToken()).drain<void>(), throwsStateError);
    });

    test('stop when cancelled, even in an endless loop', () {
      final token = CancelToken();
      final done = runWorker(_spin, token).drain<void>();
      Future<void>.delayed(const Duration(milliseconds: 200), token.cancel);
      expect(done, throwsA(isA<BenchmarkCancelled>()));
    });

    // The runtime runs only so many isolates at once. Workers that never pause
    // take every place, and the screen stops until Android closes the app. A
    // frozen program cannot time out, so that fault shows as a test that never
    // finishes.
    test(
      'leave room for the screen while the heat test runs',
      () async {
        final token = CancelToken();
        const ComputeBenchmark()
            .runSustained(const Duration(minutes: 1), token, workers: 12)
            .listen(null, onError: (_) {});
        for (var i = 0; i < 40; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        token.cancel();
      },
      timeout: const Timeout(Duration(seconds: 20)),
    );

    test('measure several cores at once', () async {
      final samples = await const ComputeBenchmark().measureCpu(
        CpuWorkload.matrix,
        CancelToken(),
        workers: 2,
      );
      expect(samples, hasLength(BenchmarkConfig.samplesPerWorkload));
      expect(samples.every((rate) => rate > 0), isTrue);
    });
  });

  group('saved checks', () {
    Future<CheckRepository> open() async {
      final checks = CheckRepository(device: await platform.deviceInfo());
      await checks.load();
      return checks;
    }

    test('are still there after a restart', () async {
      final first = await open();
      first
        ..record(HardwareTest.touch, TestOutcome.passed)
        ..startNewCheck()
        ..record(HardwareTest.wifi, TestOutcome.failed);
      await first.flush();

      final second = await open();
      expect(second.current.results.keys, [HardwareTest.wifi]);
      expect(second.history.single.results.keys, [HardwareTest.touch]);
    });

    test('an empty check is not added to the history', () async {
      final checks = await open();
      checks.startNewCheck();
      expect(checks.history, isEmpty);
      await checks.flush();
    });

    test('a damaged file is kept aside, not overwritten', () async {
      final file = File(
        '${platform.directory.path}${Platform.pathSeparator}checks.json',
      )..writeAsStringSync('{not json');
      final checks = await open();
      expect(checks.current.isEmpty, isTrue);
      expect(File('${file.path}.unreadable').readAsStringSync(), '{not json');
    });
  });

  group('speaker to microphone loop', () {
    test('passes when the microphone hears the tones', () async {
      final model = AudioLoopViewModel(platform);
      await model.run();
      expect(model.hasPassed, isTrue);
      model.dispose();
    });

    test('fails when the microphone hears nothing', () async {
      platform.hearsSpeaker = false;
      final model = AudioLoopViewModel(platform);
      await model.run();
      expect(model.hasPassed, isFalse);
      model.dispose();
    });

    test('does not record without permission', () async {
      platform.permission = PermissionState.blocked;
      final model = AudioLoopViewModel(platform);
      await model.run();
      expect(model.detections, isNull);
      expect(model.needsSettings, isTrue);
      expect(platform.calls, isNot(contains('startRecording')));
      model.dispose();
    });
  });

  test('benchmark cautions name what would distort the result', () async {
    final conditions = await platform.conditions();
    expect(
      describeCautions(conditions, isEmulator: false, isReleaseBuild: true),
      isEmpty,
    );
    expect(
      describeCautions(conditions, isEmulator: true, isReleaseBuild: false),
      hasLength(2),
    );
  });
}
