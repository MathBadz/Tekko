// Readings for the SIM, GPS, and NFC tests. A null means the phone does not
// provide that reading.

enum SimState {
  ready('Card detected'),
  empty('No card'),
  locked('Locked with a PIN'),
  networkLocked('Locked to another network'),
  disabled('Card disabled'),
  error('Card cannot be read'),
  restricted('Card restricted'),
  notReady('Still starting'),
  unknown('Unknown');

  const SimState(this.label);

  final String label;
}

class SimStatus {
  const SimStatus({
    required this.slots,
    this.carrier,
    this.network,
    this.signalLevel,
    this.dbm,
    this.isRoaming,
  });

  factory SimStatus.fromMap(Map<Object?, Object?> map) => SimStatus(
    slots: [
      for (final name in map['slots'] as List? ?? const [])
        SimState.values.asNameMap()[name] ?? SimState.unknown,
    ],
    carrier: map['carrier'] as String?,
    network: map['network'] as String?,
    signalLevel: map['signalLevel'] as int?,
    dbm: map['dbm'] as int?,
    isRoaming: map['roaming'] as bool?,
  );

  static const _barNames = ['None', 'Poor', 'Fair', 'Good', 'Great'];

  final List<SimState> slots;

  /// The company that issued the card in use.
  final String? carrier;

  /// The network the phone is connected to.
  final String? network;

  /// Bars out of four.
  final int? signalLevel;
  final int? dbm;
  final bool? isRoaming;

  bool get hasCard => slots.contains(SimState.ready);

  String? get signal {
    final level = signalLevel;
    if (level == null || level < 0 || level >= _barNames.length) return null;
    final strength = dbm == null ? '' : ', $dbm dBm';
    return '${_barNames[level]}, $level of ${_barNames.length - 1}$strength';
  }
}

class GpsStatus {
  const GpsStatus({
    required this.isEnabled,
    this.satellitesSeen,
    this.satellitesUsed,
    this.strongestSignal,
    this.accuracyMeters,
    this.secondsToFix,
  });

  factory GpsStatus.fromMap(Map<Object?, Object?> map) => GpsStatus(
    isEnabled: map['enabled'] as bool? ?? false,
    satellitesSeen: map['satellitesSeen'] as int?,
    satellitesUsed: map['satellitesUsed'] as int?,
    strongestSignal: (map['strongestSignal'] as num?)?.toDouble(),
    accuracyMeters: (map['accuracyMeters'] as num?)?.toDouble(),
    secondsToFix: map['secondsToFix'] as int?,
  );

  /// False when location is switched off in the phone's settings.
  final bool isEnabled;
  final int? satellitesSeen;
  final int? satellitesUsed;

  /// Carrier to noise of the best satellite, in dB-Hz.
  final double? strongestSignal;
  final double? accuracyMeters;

  /// Null until the receiver has worked out a position.
  final int? secondsToFix;

  bool get hasFix => secondsToFix != null;
  bool get hasSignal => hasFix || (satellitesSeen ?? 0) > 0;
}

class NfcStatus {
  const NfcStatus({required this.isEnabled, this.taps = 0, this.kind});

  factory NfcStatus.fromMap(Map<Object?, Object?> map) => NfcStatus(
    isEnabled: map['enabled'] as bool? ?? false,
    taps: map['taps'] as int? ?? 0,
    kind: map['kind'] as String?,
  );

  final bool isEnabled;

  /// Cards or tags noticed since the test started.
  final int taps;

  /// The kind of radio the last one used, such as `NfcA`.
  final String? kind;
}
