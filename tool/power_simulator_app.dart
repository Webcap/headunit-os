import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:headunit_os/theme/automotive_colors.dart';
import 'package:headunit_os/theme/automotive_theme.dart';
import 'package:headunit_os/providers/power_simulation_provider.dart';
import 'package:headunit_os/providers/vehicle_provider.dart';
import 'package:headunit_os/widgets/power_simulator_modal.dart';
import 'package:headunit_os/widgets/safe_shutdown_dialog.dart';

void main() {
  runApp(const StandalonePowerSimulatorApp());
}

class StandalonePowerSimulatorApp extends StatelessWidget {
  const StandalonePowerSimulatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => VehicleProvider()),
        ChangeNotifierProvider(
          create: (context) {
            final power = PowerSimulationProvider();
            power.attachVehicleProvider(context.read<VehicleProvider>());
            return power;
          },
        ),
      ],
      child: MaterialApp(
        title: 'HeadUnit OS — Power & Safe Shutdown Simulator',
        debugShowCheckedModeBanner: false,
        theme: AutomotiveTheme.darkTheme,
        home: const SimulatorHomeScreen(),
      ),
    );
  }
}

class SimulatorHomeScreen extends StatelessWidget {
  const SimulatorHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1218),
      appBar: AppBar(
        backgroundColor: AutomotiveColors.panelDark,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.bolt_rounded, color: AutomotiveColors.orangeAccent),
            const SizedBox(width: 10),
            Text(
              "HeadUnit OS — Hardware Power & Shutdown Simulator",
              style: GoogleFonts.spaceGrotesk(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820, maxHeight: 600),
                child: const PowerSimulatorModal(),
              ),
            ),
          ),
          const SafeShutdownOverlay(),
        ],
      ),
    );
  }
}
