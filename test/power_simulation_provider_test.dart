import 'package:flutter_test/flutter_test.dart';
import 'package:headunit_os/providers/power_simulation_provider.dart';
import 'package:headunit_os/providers/vehicle_provider.dart';

void main() {
  group('PowerSimulationProvider Tests', () {
    late PowerSimulationProvider power;
    late VehicleProvider vehicle;

    setUp(() {
      vehicle = VehicleProvider();
      power = PowerSimulationProvider();
      power.attachVehicleProvider(vehicle);
    });

    test('Initializes with default 14.2V nominal voltage and normal state', () {
      expect(power.voltage, 14.2);
      expect(power.isVbusPresent, isTrue);
      expect(power.isShutdownActive, isFalse);
      expect(power.state, PowerState.normal);
    });

    test('Transitions to lowVoltage state when voltage drops below 11.9V', () {
      power.setVoltage(11.4);
      expect(power.voltage, 11.4);
      expect(power.state, PowerState.lowVoltage);
      expect(vehicle.status.batteryVoltage, 11.4);
      expect(power.logs.first.level, 'warning');
    });

    test('Transitions to criticalVoltage state when voltage drops below 10.8V', () {
      power.setVoltage(10.2);
      expect(power.voltage, 10.2);
      expect(power.state, PowerState.criticalVoltage);
      expect(vehicle.status.batteryVoltage, 10.2);
      expect(power.logs.first.level, 'critical');
    });

    test('Triggers VBUS loss safe shutdown countdown and allows cancellation', () {
      power.simulateVbusLoss(countdownSeconds: 5);
      expect(power.isShutdownActive, isTrue);
      expect(power.isVbusPresent, isFalse);
      expect(power.voltage, 0.0);
      expect(power.currentCountdown, 5);
      expect(power.state, PowerState.vbusLossShutdown);

      // Cancel simulation
      power.cancelShutdown(restoreVoltage: 14.2);
      expect(power.isShutdownActive, isFalse);
      expect(power.isVbusPresent, isTrue);
      expect(power.voltage, 14.2);
      expect(power.state, PowerState.normal);
      expect(power.logs.first.level, 'success');
    });

    test('Applies test presets correctly', () {
      power.applyPreset('Engine Off (12.4V)');
      expect(power.voltage, 12.4);
      expect(power.state, PowerState.engineOff);

      power.applyPreset('Alternator (14.2V)');
      expect(power.voltage, 14.2);
      expect(power.state, PowerState.normal);
    });
  });
}
