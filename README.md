# Tekko

A phone testing app for repair technicians and testers, built with Flutter for Android and iOS. It checks the screen, sound, Wi-Fi and Bluetooth, memory, storage and battery, benchmarks the phone, and produces a report to share.

<img src="landing/images/home.webp" alt="Tekko home screen with demo data" width="270">

## Contents

| Folder | What it holds |
| --- | --- |
| [tekko_app](tekko_app) | The Flutter app: [how to run and check it](tekko_app/README.md) |
| [landing](landing) | The static landing page, with no build step |

How benchmark scores are made: [benchmark methodology](tekko_app/docs/BENCHMARK_METHODOLOGY.md).

## Status

- The automated tests pass, and the Android app has been run on an emulator.
- It has not been tested on a real phone.
- The iOS code has not been compiled.
- Benchmark reference values are provisional.
