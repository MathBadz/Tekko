// Tekko's moods, the short things it does in each, and the pose along the way.

import 'dart:math' as math;

import '../../domain/models/device_check.dart';
import '../../domain/models/test_result.dart';

/// One short thing Tekko does between rests.
enum MascotAct {
  hop(Duration(milliseconds: 700)),
  blink(Duration(milliseconds: 240)),
  look(Duration(milliseconds: 1200)),
  wave(Duration(milliseconds: 1200)),
  cheer(Duration(milliseconds: 1100)),
  shake(Duration(milliseconds: 900));

  const MascotAct(this.length);

  final Duration length;
}

enum MascotMood {
  ready(MascotAct.hop, [
    MascotAct.wave,
    MascotAct.blink,
    MascotAct.look,
    MascotAct.blink,
  ]),
  happy(MascotAct.cheer, [MascotAct.hop, MascotAct.wave, MascotAct.cheer]),
  worried(MascotAct.shake, [MascotAct.blink, MascotAct.look, MascotAct.shake]);

  const MascotMood(this.greeting, this.routine);

  /// Done on arrival and when tapped.
  final MascotAct greeting;

  /// Done in turn after that.
  final List<MascotAct> routine;

  /// Happy only once everything asked for has passed, never part way.
  static MascotMood of(DeviceCheck check) {
    if (check.count(TestOutcome.failed) > 0) return worried;
    return check.isClear ? happy : ready;
  }
}

/// How far each moving part is from where it rests.
class MascotPose {
  const MascotPose({
    this.lift = 0,
    this.tilt = 0,
    this.openness = 1,
    this.glance = 0,
    this.flap = 0,
    this.wave = 0,
    this.swing = 0,
  });

  /// The pose [progress] of the way through [act]. Every act ends at rest.
  factory MascotPose.of(MascotAct act, double progress) {
    final arc = math.sin(math.pi * progress);
    final turn = math.sin(2 * math.pi * progress);
    return switch (act) {
      MascotAct.hop => MascotPose(lift: 12 * arc, flap: 0.2 * arc),
      MascotAct.blink => MascotPose(openness: 1 - 0.9 * arc),
      MascotAct.look => MascotPose(glance: 5 * turn),
      // Up quickly, held while the hand swings, then down again.
      MascotAct.wave => MascotPose(
        wave: math.min(1, 4 * arc),
        swing: 8 * math.sin(6 * math.pi * progress) * arc,
      ),
      MascotAct.cheer => MascotPose(
        lift: 12 * turn.abs(),
        flap: 0.25 * turn.abs(),
      ),
      MascotAct.shake => MascotPose(
        tilt: 0.09 * math.sin(4 * math.pi * progress) * arc,
      ),
    };
  }

  /// Height off the ground, in drawing units.
  final double lift;

  /// Lean to one side, in radians, turning about the feet.
  final double tilt;

  /// How open the eyes are, from shut at 0 to open at 1.
  final double openness;

  /// Sideways look, in drawing units.
  final double glance;

  /// How far both arms have lifted with a jump, from 0 to 1.
  final double flap;

  /// How far the right arm has gone towards a full wave, from 0 to 1.
  final double wave;

  /// Side to side movement of the waving hand, in drawing units.
  final double swing;
}
