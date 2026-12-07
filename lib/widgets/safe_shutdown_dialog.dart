import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/automotive_colors.dart';
import '../providers/power_simulation_provider.dart';

class SafeShutdownOverlay extends StatelessWidget {
  const SafeShutdownOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PowerSimulationProvider>(
      builder: (context, power, _) {
        if (!power.isShutdownActive) {
          return const SizedBox.shrink();
        }

        final double progress = power.totalCountdown > 0
            ? power.currentCountdown / power.totalCountdown
            : 0.0;

        return Positioned.fill(
          child: Material(
            color: Colors.black.withAlpha(220),
            child: Center(
              child: Container(
                width: 520,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                decoration: BoxDecoration(
                  color: AutomotiveColors.panelDark.withAlpha(245),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AutomotiveColors.redAccent.withAlpha(180),
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AutomotiveColors.redAccent.withAlpha(45),
                      blurRadius: 36,
                      spreadRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header with warning indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AutomotiveColors.redAccent.withAlpha(40),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AutomotiveColors.redAccent.withAlpha(150),
                            ),
                          ),
                          child: const Icon(
                            Icons.power_off_rounded,
                            color: AutomotiveColors.redAccent,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "POWER LOSS DETECTED",
                                style: GoogleFonts.spaceGrotesk(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AutomotiveColors.redAccent,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              Text(
                                "USB-C VBUS Disconnected • Initiating Safe Shutdown",
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: AutomotiveColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Countdown Circle & Diagnostics
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 110,
                          height: 110,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 7,
                            backgroundColor: Colors.white.withAlpha(20),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AutomotiveColors.redAccent,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "${power.currentCountdown}",
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: AutomotiveColors.textPrimary,
                              ),
                            ),
                            Text(
                              "SECONDS",
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: AutomotiveColors.textSecondary,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Hardware Signals Telemetry Table
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(120),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AutomotiveColors.stroke,
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildSignalRow("VBUS Rail (+12V_PROT)", "0.0 V (COLLAPSED)", AutomotiveColors.redAccent),
                          const SizedBox(height: 5),
                          _buildSignalRow("TLV3201 Sense GPIO", "LOW (Active Shutdown)", AutomotiveColors.orangeAccent),
                          const SizedBox(height: 5),
                          _buildSignalRow("Holdup Capacitor (C1 470uF)", "DISCHARGING (~320ms window)", AutomotiveColors.electricCyan),
                          const SizedBox(height: 5),
                          _buildSignalRow("Storage / Journal State", "SYNCING & UNMOUNTING", AutomotiveColors.nativeGreen),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AutomotiveColors.electricCyan,
                              side: const BorderSide(color: AutomotiveColors.electricCyan, width: 1.5),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              power.cancelShutdown();
                            },
                            icon: const Icon(Icons.undo_rounded, size: 16),
                            label: Text(
                              "Cancel / Restore Power",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AutomotiveColors.redAccent,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              power.cancelShutdown(restoreVoltage: 0.0);
                            },
                            icon: const Icon(Icons.power_settings_new_rounded, size: 16),
                            label: Text(
                              "Complete Halt (Sim)",
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSignalRow(String label, String value, Color statusColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: GoogleFonts.inter(
              color: AutomotiveColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: GoogleFonts.jetBrainsMono(
            color: statusColor,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
