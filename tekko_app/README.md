# Tekko

A phone testing app for repair technicians and testers, for Android and iOS. It checks the screen, sound, Wi-Fi, and Bluetooth, benchmarks the phone, and produces a report to share.

## Run it

Needs Flutter 3.35 or later.

```
flutter pub get
flutter run --release
```

Use a real phone: an emulator has no real speakers, radios, or heat. Benchmark only in release mode, because debug builds are many times slower.

For iPhone you need a Mac with Xcode. Choose your team under Signing & Capabilities, and turn on *Access Wi-Fi Information* for the app ID.

## Check it

```
flutter analyze
flutter test
```

## Before publishing

- Replace the placeholder app ID `com.example.tekko_app` on both platforms.
- Set up Android release signing; it currently uses the debug key.
- Build and test on a real iPhone. The iOS code has not been compiled yet.
- Set benchmark references from a real phone. See [the methodology](docs/BENCHMARK_METHODOLOGY.md).

## Documents

- [Benchmark methodology](docs/BENCHMARK_METHODOLOGY.md): how scores are made
