# Tekko

A phone testing app for repair technicians and testers, for Android and iOS. It checks the screen, sound, cameras, buttons, sensors, Wi-Fi, Bluetooth, SIM, GPS, NFC, memory, storage, battery, and charging port, shows the phone's hardware details and live readings, benchmarks it, and produces a report to share.

A check starts with a choice: basic (10 common tests), full (every test), or manual (tap a part on the drawing of the phone).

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

## Release an Android build

Create the signing key once. It asks for a password, stores the key in `.keys` in your home folder, and writes `android/key.properties`, which Git ignores. Back up both: without them, installed copies cannot be updated.

```
pwsh tool/create_release_key.ps1
flutter build apk --release --target-platform android-arm64
```

Only 64-bit builds are released: the storage benchmark and storage test have not been checked on 32-bit phones.

## Still open

- Build and test on a real iPhone. The iOS code has not been compiled yet.
- Write the iPhone side of the camera, flash, button, charging port, sensor, unlock, SIM, GPS, and NFC tests. There they report that the test is not built yet.
- Set benchmark references from a real phone. See [the methodology](docs/BENCHMARK_METHODOLOGY.md).

## Documents

- [Benchmark methodology](docs/BENCHMARK_METHODOLOGY.md): how scores are made
