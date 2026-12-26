// Wi-Fi and Bluetooth tests.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../domain/models/hardware_test.dart';
import '../../../domain/models/wireless.dart';
import '../../core/app_scope.dart';
import '../../core/hardware_view_model.dart';
import '../../core/tekko_theme.dart';
import '../../core/test_scaffold.dart';
import '../../core/widgets.dart';
import 'wireless_view_models.dart';

const _maxListed = 20;

String? _signalText(int? dbm) =>
    dbm == null ? null : '${SignalQuality.fromDbm(dbm).label}, $dbm dBm';

String? _yesNo(bool? value) => value == null ? null : (value ? 'Yes' : 'No');

class WifiTestScreen extends StatefulWidget {
  const WifiTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<WifiTestScreen> createState() => _WifiTestScreenState();
}

class _WifiTestScreenState extends State<WifiTestScreen> with OwnsListenables {
  late final _model = own(
    WifiViewModel(AppScope.of(context).platform, AppScope.of(context).latency),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_model.start());
  }

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  String? _latencyText(LatencyReading? reading) {
    if (reading == null) return _model.isMeasuring ? 'Measuring' : null;
    if (reading.received == 0) return 'No answer';
    return '${reading.medianMs!.toStringAsFixed(0)} ms';
  }

  Map<String, String> _measurements() {
    final status = _model.status;
    final internet = _model.internet;
    final signal = _signalText(status?.signalDbm);
    return {
      if (signal != null) 'Signal': signal,
      if (status?.band case final band?) 'Band': band,
      if (internet?.medianMs case final latency?)
        'Internet latency': '${latency.toStringAsFixed(0)} ms',
      if (internet != null)
        'Failed attempts': '${internet.lossPercent.toStringAsFixed(0)}%',
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final status = _model.status;
      final internet = _model.internet;
      final isConnected = status?.isConnected ?? false;
      return TestScaffold(
        test: HardwareTest.wifi,
        guided: widget.guided,
        viewModel: _model,
        measurements: _measurements,
        canJudge: isConnected || _model.networks != null,
        instructions:
            'Join a network you trust and stand near the router. A '
            'weak signal there points to a loose or damaged antenna.',
        children: [
          if (status != null && !isConnected)
            Notice(
              message: status.isEnabled == false
                  ? 'Wi-Fi is off. Turn it on in the phone settings.'
                  : 'Not connected to Wi-Fi. Join a network in the phone '
                        'settings; this page updates by itself.',
            )
          else
            ReadingPanel(
              children: [
                ReadingRow(label: 'Network', value: status?.ssid),
                ReadingRow(
                  label: 'Signal',
                  value: _signalText(status?.signalDbm),
                ),
                ReadingRow(
                  label: 'Link speed',
                  value: status?.linkSpeedMbps == null
                      ? null
                      : '${status!.linkSpeedMbps} Mbps',
                ),
                ReadingRow(label: 'Band', value: status?.band),
                ReadingRow(label: 'Standard', value: status?.standard),
              ],
            ),
          if (isConnected) ...[
            const SectionTitle('Response time'),
            ReadingPanel(
              children: [
                ReadingRow(label: 'Router', value: _latencyText(_model.router)),
                ReadingRow(label: 'Internet', value: _latencyText(internet)),
                ReadingRow(
                  label: 'Variation',
                  value: internet?.jitterMs == null
                      ? null
                      : '${internet!.jitterMs!.toStringAsFixed(1)} ms',
                ),
                ReadingRow(
                  label: 'Failed attempts',
                  value: internet == null
                      ? null
                      : '${internet.sent - internet.received} of ${internet.sent}',
                ),
              ],
            ),
            TextButton.icon(
              onPressed: _model.isMeasuring ? null : _model.measureLatency,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(_model.isMeasuring ? 'Measuring' : 'Measure again'),
            ),
          ],
          const SectionTitle('Nearby networks'),
          if (_model.networks case final networks?)
            _SignalList(
              entries: [
                for (final network in networks)
                  (
                    network.ssid.isEmpty ? 'Hidden network' : network.ssid,
                    '${wifiBand(network.frequencyMhz)}, ${network.signalDbm} dBm',
                  ),
              ],
              emptyMessage:
                  'No networks found. With a router nearby, that '
                  'points to an antenna or radio fault.',
            ),
          const SizedBox(height: Space.s),
          OutlinedButton.icon(
            onPressed: _model.isScanning ? null : _model.scan,
            icon: const Icon(Icons.search_rounded),
            label: Text(_model.isScanning ? 'Scanning' : 'Scan for networks'),
          ),
        ],
      );
    },
  );
}

class BluetoothTestScreen extends StatefulWidget {
  const BluetoothTestScreen({super.key, this.guided});

  final GuidedStep? guided;

  @override
  State<BluetoothTestScreen> createState() => _BluetoothTestScreenState();
}

class _BluetoothTestScreenState extends State<BluetoothTestScreen>
    with OwnsListenables {
  late final _model = own(BluetoothViewModel(AppScope.of(context).platform));

  @override
  void dispose() {
    disposeOwned();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) {
      final status = _model.status;
      final devices = _model.devices;
      return TestScaffold(
        test: HardwareTest.bluetooth,
        guided: widget.guided,
        viewModel: _model,
        canJudge: _model.hasScanned || devices.isNotEmpty,
        measurements: () => {
          'Devices found': '${devices.length}',
          if (devices.isNotEmpty)
            'Strongest signal': '${devices.first.signalDbm} dBm',
        },
        instructions:
            'Turn on Bluetooth and keep earbuds, a watch, or another '
            'phone nearby. Finding any device shows the radio works.',
        children: [
          OutlinedButton.icon(
            onPressed: _model.isScanning ? null : _model.scan,
            icon: const Icon(Icons.search_rounded),
            label: Text(
              _model.isScanning
                  ? 'Scanning'
                  : _model.hasScanned
                  ? 'Scan again'
                  : 'Scan',
            ),
          ),
          if (status != null) ...[
            const SizedBox(height: Space.l),
            ReadingPanel(
              children: [
                ReadingRow(
                  label: 'Radio',
                  value: status.isEnabled ? 'On' : 'Off',
                ),
                ReadingRow(
                  label: 'Paired devices',
                  value: status.pairedCount?.toString(),
                ),
                ReadingRow(
                  label: 'Double-speed mode',
                  value: _yesNo(status.supports2M),
                ),
                ReadingRow(
                  label: 'Long-range mode',
                  value: _yesNo(status.supportsLongRange),
                ),
              ],
            ),
          ],
          if (_model.isScanning || _model.hasScanned) ...[
            SectionTitle('Nearby devices (${devices.length})'),
            _SignalList(
              entries: [
                for (final device in devices)
                  (device.name ?? 'Unnamed device', '${device.signalDbm} dBm'),
              ],
              emptyMessage: _model.isScanning
                  ? 'Looking for devices'
                  : 'Nothing found. Check that a nearby device is on and not '
                        'already connected, then scan again.',
            ),
          ],
        ],
      );
    },
  );
}

class _SignalList extends StatelessWidget {
  const _SignalList({required this.entries, required this.emptyMessage});

  final List<(String, String)> entries;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Text(emptyMessage, style: context.type.bodyMedium);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReadingPanel(
          children: [
            for (final (name, signal) in entries.take(_maxListed))
              ReadingRow(label: name, value: signal),
          ],
        ),
        if (entries.length > _maxListed)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Text(
              'and ${entries.length - _maxListed} more',
              style: context.type.bodyMedium,
            ),
          ),
      ],
    );
  }
}
