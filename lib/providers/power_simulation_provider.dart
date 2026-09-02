import 'dart:async';
import 'package:flutter/foundation.dart';
import 'vehicle_provider.dart';

enum PowerState {
  normal,          // 13.8V - 14.4V (Alternator charging, VBUS OK)
  engineOff,       // 12.2V - 12.6V (Resting battery / accessory mode)
  lowVoltage,      // 11.0V - 11.8V (Low battery warning)
  criticalVoltage, // < 10.8V (Critical undervoltage)
  vbusLossShutdown // VBUS lost, shutdown countdown active
}

class PowerLogEntry {
  final DateTime timestamp;
  final String message;
  final String level; // info, warning, critical, success

  PowerLogEntry({
    required this.message,
    required this.level,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class PowerSimulationProvider extends ChangeNotifier {
  VehicleProvider? _vehicleProvider;

  double _voltage = 14.2;
  bool _isVbusPresent = true;
  bool _isShutdownActive = false;
  int _shutdownCountdownSeconds = 5;
  int _currentCountdown = 5;
  Timer? _countdownTimer;
  bool _isDestructiveMode = false; // If true on Linux, triggers real system halt
  bool _isTransientCrankSimulating = false;

  final List<PowerLogEntry> _logs = [];

  double get voltage => _voltage;
  bool get isVbusPresent => _isVbusPresent;
  bool get isShutdownActive => _isShutdownActive;
  int get currentCountdown => _currentCountdown;
  int get totalCountdown => _shutdownCountdownSeconds;
  bool get isDestructiveMode => _isDestructiveMode;
  bool get isTransientCrankSimulating => _isTransientCrankSimulating;
  List<PowerLogEntry> get logs => List.unmodifiable(_logs);

  PowerState get state {
    if (_isShutdownActive) return PowerState.vbusLossShutdown;
    if (_voltage < 10.8) return PowerState.criticalVoltage;
    if (_voltage < 11.9) return PowerState.lowVoltage;
    if (_voltage < 13.2) return PowerState.engineOff;
    return PowerState.normal;
  }

  void attachVehicleProvider(VehicleProvider vehicle) {
    _vehicleProvider = vehicle;
    _voltage = vehicle.status.batteryVoltage;
    _isVbusPresent = _voltage > 5.0;
  }

  void _addLog(String message, {String level = 'info'}) {
    _logs.insert(0, PowerLogEntry(message: message, level: level));
    if (_logs.length > 50) {
      _logs.removeLast();
    }
    if (kDebugMode) {
      print('[PowerSimulation] [$level] $message');
    }
  }

  void _syncVehicleVoltage() {
    if (_vehicleProvider != null) {
      _vehicleProvider!.updateBatteryVoltage(double.parse(_voltage.toStringAsFixed(1)));
    }
  }

  /// Sets battery / rail voltage manually.
  void setVoltage(double newVoltage) {
    if (_isShutdownActive) {
      cancelShutdown();
    }

    _voltage = newVoltage.clamp(0.0, 16.0);
    _isVbusPresent = _voltage > 5.0;

    String level = 'info';
    if (_voltage < 10.8) {
      level = 'critical';
      _addLog('Critical undervoltage detected: ${_voltage.toStringAsFixed(1)}V', level: level);
    } else if (_voltage < 11.9) {
      level = 'warning';
      _addLog('Low battery voltage alert: ${_voltage.toStringAsFixed(1)}V', level: level);
    } else {
      _addLog('Battery voltage adjusted to ${_voltage.toStringAsFixed(1)}V (VBUS: ${_isVbusPresent ? "Present" : "Disconnected"})');
    }

    _syncVehicleVoltage();
    notifyListeners();
  }

  /// Simulates quick presets
  void applyPreset(String presetName) {
    switch (presetName) {
      case 'Alternator (14.2V)':
        setVoltage(14.2);
        _addLog('Applied preset: Alternator Charging (14.2V)', level: 'success');
        break;
      case 'Engine Off (12.4V)':
        setVoltage(12.4);
        _addLog('Applied preset: Engine Off / Rest (12.4V)');
        break;
      case 'Low Voltage (11.4V)':
        setVoltage(11.4);
        _addLog('Applied preset: Low Battery Alert (11.4V)', level: 'warning');
        break;
      case 'Critical (10.2V)':
        setVoltage(10.2);
        _addLog('Applied preset: Critical Undervoltage (10.2V)', level: 'critical');
        break;
      case 'VBUS Loss (0.0V)':
        simulateVbusLoss(countdownSeconds: 5);
        break;
    }
  }

  /// Simulates momentary starter crank voltage dip (debounced transient)
  Future<void> simulateStarterCrankDip() async {
    if (_isTransientCrankSimulating || _isShutdownActive) return;

    _isTransientCrankSimulating = true;
    final originalVoltage = _voltage;
    _addLog('Simulating engine starter crank voltage dip (14.2V -> 8.8V, 400ms)...', level: 'warning');
    notifyListeners();

    _voltage = 8.8;
    _syncVehicleVoltage();
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 400));

    _voltage = originalVoltage;
    _isTransientCrankSimulating = false;
    _addLog('Transient dip resolved. Hardware RC debounce filtered false shutdown.', level: 'success');
    _syncVehicleVoltage();
    notifyListeners();
  }

  /// Simulates VBUS power loss and triggers safe shutdown countdown.
  void simulateVbusLoss({int countdownSeconds = 5}) {
    if (_isShutdownActive) return;

    _isVbusPresent = false;
    _voltage = 0.0;
    _isShutdownActive = true;
    _shutdownCountdownSeconds = countdownSeconds;
    _currentCountdown = countdownSeconds;

    _addLog(
      'VBUS Power Lost! TLV3201 Comparator GPIO transitioned LOW. Holdup cap (470uF) active. Countdown: ${countdownSeconds}s.',
      level: 'critical',
    );

    _syncVehicleVoltage();
    notifyListeners();

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_currentCountdown > 1) {
        _currentCountdown--;
        _addLog('Safe shutdown countdown: ${_currentCountdown}s remaining...', level: 'warning');
        notifyListeners();
      } else {
        _currentCountdown = 0;
        _countdownTimer?.cancel();
        _addLog('Safe shutdown timer reached zero. System halted cleanly.', level: 'critical');
        notifyListeners();
      }
    });
  }

  /// Cancels active shutdown countdown and restores power.
  void cancelShutdown({double restoreVoltage = 14.2}) {
    if (!_isShutdownActive) return;

    _countdownTimer?.cancel();
    _isShutdownActive = false;
    _isVbusPresent = true;
    _voltage = restoreVoltage;
    _currentCountdown = _shutdownCountdownSeconds;

    _addLog('Simulation Aborted: VBUS restored. Safe shutdown cancelled.', level: 'success');
    _syncVehicleVoltage();
    notifyListeners();
  }

  /// Toggle whether real Linux system shutdown should be called on timer expiry
  void toggleDestructiveMode(bool value) {
    _isDestructiveMode = value;
    _addLog('Destructive hardware shutdown execution: ${value ? "ENABLED" : "DISABLED (Simulation Only)"}', level: value ? 'warning' : 'info');
    notifyListeners();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
