// What the phone says about its unlock sensors, and how one try went.

enum BiometricState {
  ready('Ready to try'),
  noneEnrolled('Nothing set up'),
  noHardware('No sensor found'),
  unavailable('Not responding');

  const BiometricState(this.label);

  final String label;
}

class BiometricStatus {
  const BiometricStatus({this.state, this.hasFingerprint, this.hasFace});

  factory BiometricStatus.fromMap(Map<Object?, Object?> map) => BiometricStatus(
    state: BiometricState.values.asNameMap()[map['state']],
    hasFingerprint: map['hasFingerprint'] as bool?,
    hasFace: map['hasFace'] as bool?,
  );

  /// Null when the phone cannot say until a try is made.
  final BiometricState? state;
  final bool? hasFingerprint;
  final bool? hasFace;

  bool get canTry => state == null || state == BiometricState.ready;
}

class UnlockAttempt {
  const UnlockAttempt({
    required this.isAccepted,
    this.rejections = 0,
    this.message,
  });

  factory UnlockAttempt.fromMap(Map<Object?, Object?> map) => UnlockAttempt(
    isAccepted: map['accepted']! as bool,
    rejections: map['rejected'] as int? ?? 0,
    message: map['message'] as String?,
  );

  final bool isAccepted;

  /// Times the sensor read something and did not recognise it.
  final int rejections;

  /// Why Android ended the try, when it was not the user.
  final String? message;

  /// A rejection still shows that the sensor read a finger or face.
  bool get didSenseSomething => isAccepted || rejections > 0;
}
