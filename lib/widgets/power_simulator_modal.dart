import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/automotive_colors.dart';
import '../providers/power_simulation_provider.dart';

class PowerSimulatorModal extends StatelessWidget {
  const PowerSimulatorModal({super.key});

  static void show(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const PowerSimulatorModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AutomotiveColors.panelDark.withAlpha(250),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AutomotiveColors.stroke, width: 1.2),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Container(
        width: 720,
        height: 520,
        padding: const EdgeInsets.all(18),
        child: Consumer<PowerSimulationProvider>(
          builder: (context, power, _) {
            final voltage = power.voltage;
            final isLow = voltage < 11.9;
            final isCritical = voltage < 10.8;
            final statusColor = isCritical
                ? AutomotiveColors.redAccent
                : (isLow ? AutomotiveColors.orangeAccent : AutomotiveColors.nativeGreen);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: statusColor.withAlpha(30),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: statusColor.withAlpha(120)),
                            ),
                            child: Icon(
                              isCritical
                                  ? Icons.battery_alert_rounded
                                  : (isLow ? Icons.battery_saver_rounded : Icons.battery_charging_full_rounded),
                              color: statusColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Power & Safe Shutdown Simulator",
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AutomotiveColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  "Carrier Board Rev B (CH224K PD + TLV3201 Sense)",
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: AutomotiveColors.textSecondary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: AutomotiveColors.textSecondary, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(color: AutomotiveColors.strokeSoft, height: 1),
                const SizedBox(height: 12),

                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left Column: Controls & Presets
                      Expanded(
                        flex: 6,
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Voltage Readout & Slider
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(100),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AutomotiveColors.stroke, width: 1.0),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            "BATTERY / RAIL VOLTAGE",
                                            style: GoogleFonts.jetBrainsMono(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: AutomotiveColors.textSecondary,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: statusColor.withAlpha(30),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: statusColor.withAlpha(150)),
                                          ),
                                          child: Text(
                                            "${voltage.toStringAsFixed(1)} V",
                                            style: GoogleFonts.spaceGrotesk(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: statusColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    SliderTheme(
                                      data: SliderThemeData(
                                        activeTrackColor: statusColor,
                                        inactiveTrackColor: AutomotiveColors.stroke,
                                        thumbColor: AutomotiveColors.textPrimary,
                                        overlayColor: statusColor.withAlpha(40),
                                      ),
                                      child: Slider(
                                        value: voltage.clamp(8.0, 16.0),
                                        min: 8.0,
                                        max: 16.0,
                                        divisions: 80,
                                        onChanged: (val) => power.setVoltage(val),
                                      ),
                                    ),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text("8V", style: GoogleFonts.jetBrainsMono(fontSize: 9, color: AutomotiveColors.textMuted)),
                                        Text("12V (Threshold)", style: GoogleFonts.jetBrainsMono(fontSize: 9, color: AutomotiveColors.textMuted)),
                                        Text("16V", style: GoogleFonts.jetBrainsMono(fontSize: 9, color: AutomotiveColors.textMuted)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Quick Presets
                              Text(
                                "TEST PRESETS",
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AutomotiveColors.textSecondary,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _buildPresetButton(
                                    label: "14.2V Run",
                                    color: AutomotiveColors.nativeGreen,
                                    onTap: () => power.applyPreset('Alternator (14.2V)'),
                                  ),
                                  _buildPresetButton(
                                    label: "12.4V Rest",
                                    color: AutomotiveColors.electricCyan,
                                    onTap: () => power.applyPreset('Engine Off (12.4V)'),
                                  ),
                                  _buildPresetButton(
                                    label: "11.4V Low",
                                    color: AutomotiveColors.orangeAccent,
                                    onTap: () => power.applyPreset('Low Voltage (11.4V)'),
                                  ),
                                  _buildPresetButton(
                                    label: "10.2V Crit",
                                    color: AutomotiveColors.redAccent,
                                    onTap: () => power.applyPreset('Critical (10.2V)'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Trigger Buttons
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AutomotiveColors.redAccent.withAlpha(200),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: () {
                                        Navigator.pop(context);
                                        power.simulateVbusLoss(countdownSeconds: 5);
                                      },
                                      icon: const Icon(Icons.power_off_rounded, size: 15),
                                      label: Text(
                                        "VBUS Loss",
                                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AutomotiveColors.electricCyan,
                                        side: const BorderSide(color: AutomotiveColors.electricCyan),
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: power.isTransientCrankSimulating
                                          ? null
                                          : () => power.simulateStarterCrankDip(),
                                      icon: power.isTransientCrankSimulating
                                          ? const SizedBox(
                                              width: 12,
                                              height: 12,
                                              child: CircularProgressIndicator(strokeWidth: 2, color: AutomotiveColors.electricCyan),
                                            )
                                          : const Icon(Icons.speed_rounded, size: 15),
                                      label: Text(
                                        "Crank Dip",
                                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Right Column: Live Event Log
                      Expanded(
                        flex: 5,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(140),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AutomotiveColors.stroke, width: 1.0),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.receipt_long_rounded, color: AutomotiveColors.electricCyan, size: 15),
                                  const SizedBox(width: 6),
                                  Text(
                                    "POWER EVENT LOG",
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AutomotiveColors.textSecondary,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Expanded(
                                child: power.logs.isEmpty
                                    ? Center(
                                        child: Text(
                                          "No power events logged yet.\nAdjust voltage or trigger power events.",
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.inter(fontSize: 11, color: AutomotiveColors.textMuted),
                                        ),
                                      )
                                    : ListView.builder(
                                        itemCount: power.logs.length,
                                        itemBuilder: (context, index) {
                                          final log = power.logs[index];
                                          Color logColor = AutomotiveColors.textPrimary;
                                          if (log.level == 'critical') logColor = AutomotiveColors.redAccent;
                                          if (log.level == 'warning') logColor = AutomotiveColors.orangeAccent;
                                          if (log.level == 'success') logColor = AutomotiveColors.nativeGreen;

                                          final timeStr = "${log.timestamp.hour.toString().padLeft(2, '0')}:${log.timestamp.minute.toString().padLeft(2, '0')}:${log.timestamp.second.toString().padLeft(2, '0')}";

                                          return Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 2.5),
                                            child: RichText(
                                              text: TextSpan(
                                                children: [
                                                  TextSpan(
                                                    text: "[$timeStr] ",
                                                    style: GoogleFonts.jetBrainsMono(
                                                      fontSize: 9.5,
                                                      color: AutomotiveColors.textMuted,
                                                    ),
                                                  ),
                                                  TextSpan(
                                                    text: log.message,
                                                    style: GoogleFonts.jetBrainsMono(
                                                      fontSize: 10.0,
                                                      color: logColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPresetButton({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withAlpha(100)),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }
}
