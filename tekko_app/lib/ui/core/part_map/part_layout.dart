// Where each tested part sits on the drawing of the phone.

import 'dart:ui';

import '../../../domain/models/hardware_test.dart';

enum PhoneFace {
  front('Front'),
  back('Back'),
  inside('Inside');

  const PhoneFace(this.label);

  final String label;

  List<PartSpot> get spots =>
      PartSpot.all.where((spot) => spot.face == this).toList(growable: false);
}

/// Where a part's name is written. [onPart] writes it on the part itself.
enum LabelSide { left, right, below, onPart }

/// All positions are in the drawing's own units, see [PartSpot.drawing].
class PartSpot {
  const PartSpot(
    this.test,
    this.face,
    this.name,
    this.bounds,
    this.side, [
    this.labelY = 0,
  ]);

  static const drawing = Size(350, 448);
  static const body = Rect.fromLTWH(101, 36, 148, 352);
  static const screen = Rect.fromLTWH(108, 66, 134, 294);

  static const _labelSize = Size(94, 46);
  static const _belowSize = Size(130, 46);

  final HardwareTest test;
  final PhoneFace face;

  /// Short enough to sit beside the phone.
  final String name;
  final Rect bounds;
  final LabelSide side;

  /// Height of the middle of the name, when it sits beside or below the phone.
  final double labelY;

  Rect get labelBounds => switch (side) {
    LabelSide.left => Rect.fromLTWH(
      0,
      labelY - _labelSize.height / 2,
      _labelSize.width,
      _labelSize.height,
    ),
    LabelSide.right => Rect.fromLTWH(
      drawing.width - _labelSize.width,
      labelY - _labelSize.height / 2,
      _labelSize.width,
      _labelSize.height,
    ),
    LabelSide.below => Rect.fromCenter(
      center: Offset(body.center.dx, labelY),
      width: _belowSize.width,
      height: _belowSize.height,
    ),
    LabelSide.onPart => bounds,
  };

  static PartSpot of(HardwareTest test) =>
      all.firstWhere((spot) => spot.test == test);

  static const all = [
    PartSpot(
      HardwareTest.pixels,
      PhoneFace.front,
      'Pixels',
      Rect.fromLTWH(116, 106, 118, 48),
      LabelSide.onPart,
    ),
    PartSpot(
      HardwareTest.touch,
      PhoneFace.front,
      'Touch',
      Rect.fromLTWH(116, 162, 118, 48),
      LabelSide.onPart,
    ),
    PartSpot(
      HardwareTest.multiTouch,
      PhoneFace.front,
      'Multi-touch',
      Rect.fromLTWH(116, 218, 118, 48),
      LabelSide.onPart,
    ),
    PartSpot(
      HardwareTest.refreshRate,
      PhoneFace.front,
      'Refresh rate',
      Rect.fromLTWH(116, 274, 118, 48),
      LabelSide.onPart,
    ),
    PartSpot(
      HardwareTest.proximity,
      PhoneFace.front,
      'Proximity',
      Rect.fromLTWH(130, 46, 8, 8),
      LabelSide.left,
      50,
    ),
    PartSpot(
      HardwareTest.frontCamera,
      PhoneFace.front,
      'Front camera',
      Rect.fromLTWH(168, 77, 14, 14),
      LabelSide.left,
      96,
    ),
    PartSpot(
      HardwareTest.microphone,
      PhoneFace.front,
      'Microphone',
      Rect.fromLTWH(132, 371, 8, 8),
      LabelSide.left,
      375,
    ),
    PartSpot(
      HardwareTest.earpiece,
      PhoneFace.front,
      'Earpiece',
      Rect.fromLTWH(148, 42, 54, 17),
      LabelSide.right,
      50,
    ),
    PartSpot(
      HardwareTest.buttons,
      PhoneFace.front,
      'Buttons',
      Rect.fromLTWH(249.5, 112, 4.5, 86),
      LabelSide.right,
      155,
    ),
    PartSpot(
      HardwareTest.speakers,
      PhoneFace.front,
      'Speakers',
      Rect.fromLTWH(204, 373, 22, 4),
      LabelSide.right,
      375,
    ),
    PartSpot(
      HardwareTest.chargingPort,
      PhoneFace.front,
      'Charging port',
      Rect.fromLTWH(162, 371.5, 26, 7),
      LabelSide.below,
      424,
    ),
    PartSpot(
      HardwareTest.rearCamera,
      PhoneFace.back,
      'Rear camera',
      Rect.fromLTWH(119, 55, 26, 69),
      LabelSide.left,
      68,
    ),
    PartSpot(
      HardwareTest.flash,
      PhoneFace.back,
      'Flash',
      Rect.fromLTWH(151, 84, 10, 10),
      LabelSide.right,
      89,
    ),
    PartSpot(
      HardwareTest.nfc,
      PhoneFace.back,
      'NFC',
      Rect.fromLTWH(147, 168, 56, 56),
      LabelSide.left,
      196,
    ),
    PartSpot(
      HardwareTest.biometrics,
      PhoneFace.back,
      'Fingerprint',
      Rect.fromLTWH(156, 271, 38, 38),
      LabelSide.right,
      290,
    ),
    PartSpot(
      HardwareTest.ram,
      PhoneFace.inside,
      'RAM',
      Rect.fromLTWH(118, 68, 50, 24),
      LabelSide.left,
      70,
    ),
    PartSpot(
      HardwareTest.storage,
      PhoneFace.inside,
      'Storage',
      Rect.fromLTWH(118, 106, 50, 24),
      LabelSide.left,
      116,
    ),
    PartSpot(
      HardwareTest.sim,
      PhoneFace.inside,
      'SIM, signal',
      Rect.fromLTWH(118, 142, 50, 24),
      LabelSide.left,
      162,
    ),
    PartSpot(
      HardwareTest.battery,
      PhoneFace.inside,
      'Battery',
      Rect.fromLTWH(118, 188, 114, 132),
      LabelSide.left,
      254,
    ),
    PartSpot(
      HardwareTest.vibration,
      PhoneFace.inside,
      'Vibration',
      Rect.fromLTWH(118, 334, 46, 22),
      LabelSide.left,
      345,
    ),
    PartSpot(
      HardwareTest.wifi,
      PhoneFace.inside,
      'Wi-Fi',
      Rect.fromLTWH(182, 63, 50, 22),
      LabelSide.right,
      66,
    ),
    PartSpot(
      HardwareTest.bluetooth,
      PhoneFace.inside,
      'Bluetooth',
      Rect.fromLTWH(182, 93, 50, 22),
      LabelSide.right,
      112,
    ),
    PartSpot(
      HardwareTest.gps,
      PhoneFace.inside,
      'GPS',
      Rect.fromLTWH(182, 123, 50, 22),
      LabelSide.right,
      158,
    ),
    PartSpot(
      HardwareTest.motion,
      PhoneFace.inside,
      'Motion',
      Rect.fromLTWH(182, 153, 50, 20),
      LabelSide.right,
      204,
    ),
    PartSpot(
      HardwareTest.audioLoop,
      PhoneFace.inside,
      'Mic loop',
      Rect.fromLTWH(182, 331, 50, 28),
      LabelSide.right,
      345,
    ),
  ];
}
