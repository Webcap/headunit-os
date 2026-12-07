import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/aa_protocol_types.dart';
import '../models/projection_state.dart';
import 'android_auto_engine.dart';

/// Event emitted by WirelessAABridge as the connection lifecycle progresses.
class AAConnectionEvent {
  final AAConnectionStep step;
  final String message;
  final Map<String, dynamic>? data;

  const AAConnectionEvent({
    required this.step,
    required this.message,
    this.data,
  });
}

/// WirelessAABridge orchestrates the full Wireless Android Auto connection:
///
/// On Linux/RPi:
///   1. Creates a Wi-Fi hotspot via nmcli (HeadUnit-OS SSID)
///   2. Binds the native AA protocol socket (port 50001) so it's listening
///      before the phone is told where to dial in
///   3. Makes the device Bluetooth-discoverable as "HeadUnit-OS"
///   4. Spawns scripts/aa_wireless_handoff.py, which registers the Android
///      Auto Wireless RFCOMM profile with BlueZ and performs the Wi-Fi
///      credential handshake when the phone connects — without that SDP
///      record the phone treats us as plain headphones and never initiates
///      projection
///   5. Emits AAConnectionEvent stream for the Flutter UI, driven by the
///      handoff daemon's stdout events and the engine's socket state
///
/// On Windows (development simulation):
///   - Replays the same lifecycle events with artificial delays so the
///     connection wizard UI can be developed and tested without Linux hardware.
class WirelessAABridge {
  static final WirelessAABridge _instance = WirelessAABridge._internal();
  factory WirelessAABridge() => _instance;
  WirelessAABridge._internal() {
    _engineStateSub = AndroidAutoEngine().stateStream.listen((state) {
      if (state == AAEngineState.streamingActive) {
        _isRunning = true;
        _emit(AAConnectionStep.streaming, 'Android Auto streaming',
            data: {'deviceName': 'Android Phone'});
      }
    });
  }

  Process? _handoffProcess;
  Process? _handoffLogProcess;
  StreamSubscription<AAEngineState>? _engineStateSub;
  bool _isRunning = false;

  final StreamController<AAConnectionEvent> _eventController =
      StreamController<AAConnectionEvent>.broadcast();

  Stream<AAConnectionEvent> get events => _eventController.stream;
  bool get isRunning => _isRunning;

  // ── Configuration constants ──────────────────────────────────────────────
  static const String _hotspotConnectionName = 'HeadUnit-OS';
  static const String _hotspotSsid = 'HeadUnit-OS';
  static const String _hotspotPassword = 'headunit2024';
  static const String _bluetoothAlias = 'HeadUnit-OS';

  static const int _aaTcpPort = 50001;

  // ── Public API ───────────────────────────────────────────────────────────

  /// Registers the AA Wireless SDP profile for the app's entire lifetime.
  /// Called once at startup (ProjectionProvider constructor).
  ///
  /// This must NOT be scoped to the wizard session: phones read a Bluetooth
  /// device's service list when they pair or reconnect and cache it. If the
  /// profile only existed while the wizard was open, a phone that paired at
  /// any other moment would permanently classify the head unit as
  /// headphones and never initiate the Android Auto handshake.
  Future<void> ensureHandoffDaemon() async {
    if (Platform.isWindows || _handoffProcess != null || _handoffLogProcess != null) return;
    await _launchBtHandoffDaemon();
  }

  /// Start the wireless Android Auto session.
  Future<void> startWirelessAndroidAuto() async {
    if (_isRunning) return;
    _isRunning = true;

    if (Platform.isWindows) {
      await _runWindowsSimulation();
    } else {
      await _runLinuxNative();
    }
  }

  /// Stop the session and clean up hotspot + BT discoverability. The
  /// handoff daemon deliberately stays alive — the SDP profile must remain
  /// advertised so the phone can re-initiate later.
  Future<void> stopWirelessAndroidAuto() async {
    _isRunning = false;

    AndroidAutoEngine().stopSession();

    if (!Platform.isWindows) {
      try {
        await Process.run('sudo', ['/usr/bin/systemctl', 'stop', 'openauto.service']);
        await Process.run('sudo', ['nmcli', 'connection', 'down', _hotspotConnectionName]);
        await Process.run('bluetoothctl', ['discoverable', 'off']);
        await Process.run('bluetoothctl', ['pairable', 'off']);
      } catch (e) {
        if (kDebugMode) print('[WirelessAABridge] Cleanup error: $e');
      }
    }

    _emit(AAConnectionStep.idle, 'Disconnected');
  }

  /// Forward a touch input event to the native AA engine (Channel 4).
  void sendTouchEvent(double normalizedX, double normalizedY, int action) {
    // action: 0=DOWN, 1=MOVE, 2=UP
    AndroidAutoEngine().sendTouchEvent(x: normalizedX, y: normalizedY, action: action);
  }

  // ── Linux native flow ────────────────────────────────────────────────────

  Future<void> _runLinuxNative() async {
    try {
      // Step 1: Wi-Fi hotspot (must be up before the phone connects so
      // aa_wireless_handoff.py advertises 192.168.50.1, not a client LAN IP).
      _emit(AAConnectionStep.hotspotCreating, 'Creating Wi-Fi hotspot…');
      await _createHotspot();

      // NOTE: Do NOT bind TCP port 50001 inside Flutter (AndroidAutoEngine) on
      // Linux — OpenAuto (autoapp / openauto.service) owns port 50001 and
      // performs the real TLS + protobuf + H.264 Android Auto protocol.
      // Binding 50001 here would either hijack the phone's connection or crash
      // autoapp with "Address already in use".

      // Step 2: Bluetooth discoverable
      _emit(AAConnectionStep.bluetoothDiscoverable,
          'Waiting for Bluetooth pairing…',
          data: {'btName': _bluetoothAlias});
      await _makeBluetoothDiscoverable();

      // Step 3: Ensure the handoff daemon is running (either via standalone
      // aa-wireless-handoff.service or spawned directly) to advertise the SDP
      // profile and perform the RFCOMM credential handshake.
      _emit(AAConnectionStep.waitingForPhone,
          'Pair your phone via Bluetooth: "$_bluetoothAlias" (re-pair if already paired)');
      await ensureHandoffDaemon();

    } catch (e) {
      _emit(AAConnectionStep.error, 'Connection failed: $e');
      _isRunning = false;
      if (kDebugMode) print('[WirelessAABridge] Fatal error: $e');
    }
  }

  /// Locates the handoff daemon script — repo-relative when running via
  /// `flutter run` from the project root, /usr/local/bin when installed as a
  /// kiosk appliance.
  String? _resolveHandoffScriptPath() {
    const candidates = [
      'scripts/aa_wireless_handoff.py',
      '/usr/local/bin/aa_wireless_handoff.py',
    ];
    for (final path in candidates) {
      if (File(path).existsSync()) return path;
    }
    return null;
  }

  Future<void> _launchBtHandoffDaemon() async {
    // Prefer the standalone aa-wireless-handoff.service when installed and
    // active: running it outside headunit.service prevents systemd's
    // Conflicts=headunit.service (on openauto.service) from killing the RFCOMM
    // handoff daemon mid-handshake. We tail its journal for live EVENT: lines.
    try {
      final svc = await Process.run('systemctl', ['is-active', '--quiet', 'aa-wireless-handoff.service']);
      if (svc.exitCode == 0) {
        if (kDebugMode) {
          print('[WirelessAABridge] Using active aa-wireless-handoff.service (tailing journal)');
        }
        _handoffLogProcess = await Process.start('journalctl', [
          '-u', 'aa-wireless-handoff.service',
          '-f', '-n', '0', '-o', 'cat',
        ]);
        _handoffLogProcess!.stdout.transform(const SystemEncoding().decoder).listen((chunk) {
          for (final line in chunk.split('\n')) {
            final trimmed = line.trim();
            if (trimmed.isNotEmpty) _handleHandoffLine(trimmed);
          }
        });
        _handoffLogProcess!.exitCode.then((_) {
          _handoffLogProcess = null;
        });
        return;
      }
    } catch (_) {
      // systemctl/journalctl unavailable — fall back to spawning script directly.
    }

    final scriptPath = _resolveHandoffScriptPath();
    if (scriptPath == null) {
      _emit(AAConnectionStep.error,
          'aa_wireless_handoff.py not found — run from the repo root or install it to /usr/local/bin');
      _isRunning = false;
      return;
    }

    _handoffProcess = await Process.start('python3', [
      scriptPath,
      '--ssid', _hotspotSsid,
      '--psk', _hotspotPassword,
      '--ip', '192.168.50.1',
      '--port', '$_aaTcpPort',
    ]);

    _handoffProcess!.stdout.transform(const SystemEncoding().decoder).listen((chunk) {
      for (final line in chunk.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.isNotEmpty) _handleHandoffLine(trimmed);
      }
    });

    _handoffProcess!.stderr.transform(const SystemEncoding().decoder).listen((line) {
      if (kDebugMode) print('[AAHandoff][err] $line');
    });

    // The daemon should live for the whole app run — clear the handle on
    // exit so ensureHandoffDaemon() can respawn it, and surface the failure
    // if a session was in flight.
    _handoffProcess!.exitCode.then((code) {
      _handoffProcess = null;
      if (_isRunning && code != 0) {
        _emit(AAConnectionStep.error, 'Bluetooth handoff daemon exited (code $code)');
      }
    });
  }

  void _handleHandoffLine(String line) {
    if (kDebugMode) print('[AAHandoff] $line');
    if (!line.startsWith('EVENT:')) return;
    final event = line.substring('EVENT:'.length);

    if (event.startsWith('PHONE_CONNECTED')) {
      // The phone can initiate at any moment (e.g. right after pairing,
      // with the wizard closed). Ensure the hotspot is up; OpenAuto (not
      // Flutter) will bind TCP port 50001 once credentials are exchanged.
      _isRunning = true;
      _createHotspot().catchError((e) {
        if (kDebugMode) print('[WirelessAABridge] Auto hotspot-up failed: $e');
      });
      _emit(AAConnectionStep.tlsHandshake,
          'Phone connected — exchanging Wi-Fi credentials…');
    } else if (event.startsWith('CREDENTIALS_SENT') ||
        event.startsWith('OPENAUTO_PROJECTION_STARTED') ||
        event.startsWith('HANDOFF_COMPLETE_RFCOMM_CLOSED')) {
      _emit(AAConnectionStep.channelDiscovery,
          'Phone joining hotspot & launching OpenAuto projection…');
    } else if (event.startsWith('PHONE_DISCONNECTED')) {
      // BT link dropping is normal once projection is streaming over Wi-Fi;
      // only treat it as a setback if the TCP session isn't up yet.
      if (!AndroidAutoEngine().isSessionActive) {
        _emit(AAConnectionStep.waitingForPhone,
            'Bluetooth dropped — reconnect your phone to "$_bluetoothAlias"');
      }
    } else if (event.startsWith('ERROR')) {
      final errorMsg = event.substring('ERROR'.length).trim();
      // Ignore normal post-handoff RFCOMM reset errors
      if (errorMsg.contains('104') || errorMsg.toLowerCase().contains('reset')) {
        _emit(AAConnectionStep.channelDiscovery,
            'Wi-Fi handoff complete — connecting projection…');
      } else {
        _emit(AAConnectionStep.error, errorMsg);
      }
    }
  }

  Future<void> _createHotspot() async {
    // Check if the profile already exists; create it preferring 5 GHz (channel 36)
    // to avoid 2.4 GHz Bluetooth co-channel contention.
    final check = await Process.run('sudo', ['nmcli', 'connection', 'show', _hotspotConnectionName]);
    if (check.exitCode != 0) {
      final result = await Process.run('sudo', [
        'nmcli',
        'connection', 'add',
        'type', 'wifi',
        'con-name', _hotspotConnectionName,
        'ssid', _hotspotSsid,
        'mode', 'ap',
        '802-11-wireless.band', 'a',
        '802-11-wireless.channel', '36',
        'ipv4.addresses', '192.168.50.1/24',
        'ipv4.method', 'shared',
        'wifi-sec.key-mgmt', 'wpa-psk',
        'wifi-sec.psk', _hotspotPassword,
        'autoconnect', 'no',
      ]);
      if (result.exitCode != 0) {
        throw Exception('nmcli create failed: ${result.stderr}');
      }
    }

    await Process.run('sudo', [
      'nmcli', 'connection', 'modify', _hotspotConnectionName,
      'ipv4.addresses', '192.168.50.1/24',
      'ipv4.method', 'shared',
      'autoconnect', 'no',
    ]);

    var up = await Process.run('sudo', ['nmcli', 'connection', 'up', _hotspotConnectionName]);
    if (up.exitCode != 0) {
      // Adapter may not support 5 GHz AP mode — fall back to auto-band.
      await Process.run('sudo', [
        'nmcli', 'connection', 'modify', _hotspotConnectionName,
        '802-11-wireless.band', '',
        '802-11-wireless.channel', '',
      ]);
      up = await Process.run('sudo', ['nmcli', 'connection', 'up', _hotspotConnectionName]);
      if (up.exitCode != 0) {
        throw Exception('nmcli up failed: ${up.stderr}');
      }
    }

    if (kDebugMode) {
      print('[WirelessAABridge] Hotspot active: SSID=$_hotspotSsid pass=$_hotspotPassword');
    }
  }

  Future<void> _makeBluetoothDiscoverable() async {
    // Rename device, enable discoverable and pairable modes.
    await Process.run('bluetoothctl', ['system-alias', _bluetoothAlias]);
    await Process.run('bluetoothctl', ['discoverable', 'on']);
    await Process.run('bluetoothctl', ['pairable', 'on']);
    if (kDebugMode) {
      print('[WirelessAABridge] Bluetooth discoverable as: $_bluetoothAlias');
    }
  }

  // ── Windows simulation flow ──────────────────────────────────────────────

  Future<void> _runWindowsSimulation() async {
    const delays = [
      (800, AAConnectionStep.hotspotCreating, 'Creating Wi-Fi hotspot…', null),
      (2200, AAConnectionStep.bluetoothDiscoverable, 'Select "HeadUnit-OS" on your phone\'s Bluetooth menu', {'btName': _bluetoothAlias}),
      (3500, AAConnectionStep.waitingForPhone, 'Open Android Auto on your phone…', null),
      (2000, AAConnectionStep.tlsHandshake, 'Securing TLS connection…', null),
      (1200, AAConnectionStep.channelDiscovery, 'Negotiating video & audio channels…', null),
      (1000, AAConnectionStep.streaming, 'Android Auto streaming', {'deviceName': 'Pixel 9 Pro', 'phoneBattery': 78}),
    ];

    for (final (delayMs, step, msg, data) in delays) {
      if (!_isRunning) return;
      await Future.delayed(Duration(milliseconds: delayMs));
      if (!_isRunning) return;
      _emit(step, msg, data: data);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  void _emit(AAConnectionStep step, String message, {Map<String, dynamic>? data}) {
    if (!_eventController.isClosed) {
      _eventController.add(AAConnectionEvent(step: step, message: message, data: data));
    }
    if (kDebugMode) {
      print('[WirelessAABridge] [$step] $message');
    }
  }

  void dispose() {
    _handoffLogProcess?.kill();
    _handoffLogProcess = null;
    _engineStateSub?.cancel();
    _engineStateSub = null;
    _eventController.close();
  }
}
