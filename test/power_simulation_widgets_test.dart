import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:headunit_os/providers/power_simulation_provider.dart';
import 'package:headunit_os/providers/vehicle_provider.dart';
import 'package:headunit_os/widgets/safe_shutdown_dialog.dart';
import 'package:headunit_os/widgets/power_simulator_modal.dart';

void main() {
  group('Power Simulation Widget Tests', () {
    late PowerSimulationProvider power;
    late VehicleProvider vehicle;

    setUp(() {
      vehicle = VehicleProvider();
      power = PowerSimulationProvider();
      power.attachVehicleProvider(vehicle);
    });

    testWidgets('SafeShutdownOverlay renders when shutdown is active', (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<VehicleProvider>.value(value: vehicle),
            ChangeNotifierProvider<PowerSimulationProvider>.value(value: power),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SizedBox.expand(
                child: Stack(
                  children: [
                    Text('Dashboard'),
                    SafeShutdownOverlay(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // Initially inactive
      expect(find.text('POWER LOSS DETECTED'), findsNothing);

      // Trigger shutdown
      power.simulateVbusLoss(countdownSeconds: 5);
      await tester.pump();

      expect(find.text('POWER LOSS DETECTED'), findsOneWidget);
      expect(find.text('USB-C VBUS Disconnected • Initiating Safe Shutdown'), findsOneWidget);
      expect(find.text('Cancel / Restore Power'), findsOneWidget);

      // Tap cancel button
      await tester.tap(find.text('Cancel / Restore Power'));
      await tester.pump();

      expect(find.text('POWER LOSS DETECTED'), findsNothing);
    });

    testWidgets('PowerSimulatorModal opens and allows voltage modification', (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<VehicleProvider>.value(value: vehicle),
            ChangeNotifierProvider<PowerSimulationProvider>.value(value: power),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: PowerSimulatorModal(),
            ),
          ),
        ),
      );

      expect(find.text('Power & Safe Shutdown Simulator'), findsOneWidget);
      expect(find.text('BATTERY / RAIL VOLTAGE'), findsOneWidget);
      expect(find.text('11.4V Low'), findsOneWidget);

      // Tap preset
      await tester.tap(find.text('11.4V Low'));
      await tester.pump();

      expect(power.voltage, 11.4);
      expect(power.state, PowerState.lowVoltage);
    });
  });
}
