# Benchmark methodology

How Tekko measures speed, how readings become scores, and what the numbers cannot tell you. Every value named here lives in [`benchmark_config.dart`](../lib/domain/benchmark/benchmark_config.dart).

## Principles

1. **Same work everywhere.** Processor and memory code is Dart compiled ahead of time, so Android and iOS run the same workloads.
2. **Check the answer.** Each processor workload has one correct result. A wrong result stops the run, because a fast wrong answer is worthless and may point to a faulty chip.
3. **Repeat and show the spread.** Speed is the median of several samples. The spread (standard deviation as a share of the mean) is shown beside it, and above 8% the reading is marked unsteady.
4. **Peak and sustained are separate.** A short score says how fast a phone can be. Only the heat test says whether it stays that fast.
5. **Say what is missing.** No overall score is given unless every part ran.

## What is measured

| Part | Weight | Method | Samples |
| --- | --- | --- | --- |
| Single core | 25% | Seven workloads in one isolate | 5 × 200 ms each |
| All cores | 25% | The same seven, one isolate per core up to eight, started together, rates added up | 5 × 200 ms each |
| Storage | 20% | 128 MB file: large reads and writes (1 MB), random reads (4 KB), saved writes (4 KB) | 3 each |
| Memory | 15% | 64 MB copy, and access delay from a random pointer chain over 32 MB | 5 each |
| Rendering | 15% | A fixed moving 2D scene for 6 s after 1 s of warm-up | 5 groups of frames |

**Processor workloads:** SHA-256 hashing, compression, route finding, text processing, physics, matrix multiplication, and image blur. They mix whole-number, floating-point, and memory-heavy work. There is a 1.2 s rest between workloads so heat from one does not slow the next.

**Memory:** the buffers are larger than typical phone caches, because a small buffer would measure the cache instead. The copy buffer meets the STREAM guideline of four times the cache on most phones; the 32 MB chain may be partly cached on chips with very large caches. In the pointer chain each read depends on the last, so the processor cannot fetch ahead.

**Storage:** the system's file cache lives in RAM, so cached reads would measure memory. Android is told to drop the file from its cache (`posix_fadvise`), and iOS is told not to cache it (`F_NOCACHE`). Saved writes wait until data is permanent: `fsync` on Android, `F_FULLFSYNC` on iOS. The file holds random bytes, because some phones compress data before storing it. It is deleted afterwards.

**Rendering:** the score uses the 90th percentile of frame cost (build plus raster time): nine frames in ten were at least this quick. It does not use frames per second. Frame rate is capped by the display, so a fast phone with a 60 Hz screen would look slow.

## From reading to score

1. Each reading is divided by a reference value and multiplied by 1000. When lower is better, the division is reversed.
2. A part's score is the geometric mean of its readings, so one very high reading cannot hide a poor one.
3. The overall score is the weighted geometric mean of the five parts.

**1000 means "equal to the reference values", not "a typical phone".** Version 1 references are provisional. Processor and memory values were measured on one laptop (Intel Core i5-13420H) and rounded; that laptop was busy, and samples varied by 5 to 16%. The all-cores reference is eight times the single-core one, which no real eight-core chip reaches. Storage and rendering references are chosen round numbers, not measurements.

Before scores are published or compared with other apps, replace the references with values from a real mid-range phone and raise `BenchmarkConfig.version`. Reports store the version, and scores from different versions must not be compared.

To measure the processor and memory references again (compile first, because `dart run` uses a different compiler mode):

```
dart compile exe tool/measure_references.dart -o measure_references.exe
```

## Heat test

Every core, up to eight, works for 3, 10, or 20 minutes in 10-second loops. Eight is the most the runtime runs side by side. Each worker rests for 1 ms after every 100 ms of work so the screen can respond; without that rest, a phone with eight or more cores froze.

**Stability = slowest loop ÷ fastest loop × 100**, the same definition 3DMark uses for its stress tests. Tekko describes 90% or more as holding speed, and under 75% as slowing down a lot. Those two limits are this project's guidance, not an industry standard. Compare a phone with the same model, or with itself before a repair.

The percentage alone does not prove a heat problem, because one interruption can lower it. Read the chart: heat shows as a drop that stays low, while another app shows as a short dip that recovers.

Android's thermal headroom is read at most once every 11 seconds, because the system rejects more frequent requests. Many phones do not support it.

## For repeatable results

- Battery above 20%, not charging, power saving off.
- Let the phone cool for a few minutes and take it out of its case.
- Close other apps and leave the phone alone during the run.
- Run it twice. If the scores differ by more than the spread shown, something else is using the phone.

The app checks battery, charging, power saving, heat, and emulators, and adds a warning to the report.

## Limits

- **Not comparable with Geekbench, AnTuTu, or 3DMark.** Workloads and references differ.
- **Dart, not hand-tuned native code.** It does not use the graphics chip for computing, AI hardware, or special processor instructions, so it understates the best an optimised app can do.
- **Rendering is 2D.** It reflects app smoothness, not 3D games.
- **Fast and slow cores.** The system decides which core runs the single-core test.
- **Storage** results depend on free space and file-system encryption, and small files may be served partly by the drive's own cache.
- **Benchmark detection.** Some phones have been caught treating known benchmark apps differently. Tekko cannot rule that out.

## Sources

- [Geekbench 6 benchmark internals](https://www.geekbench.com/doc/geekbench6-benchmark-internals.pdf): rests between workloads, geometric means, reference machine
- [STREAM rules](https://www.cs.virginia.edu/stream/ref.html): buffers at least four times the size of the cache
- [UL Solutions: stress test stability](https://support.benchmarks.ul.com/support/solutions/articles/44002134931)
- [Android Thermal API](https://developer.android.com/games/optimize/adpf/thermal)
- [Android Jetpack Benchmark](https://developer.android.com/topic/performance/benchmarking/microbenchmark-overview): thermal throttling and compiled builds
- [Flutter FrameTiming](https://api.flutter.dev/flutter/dart-ui/FrameTiming-class.html)
- [Apple `fsync` manual](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man2/fsync.2.html): why `F_FULLFSYNC` is needed
