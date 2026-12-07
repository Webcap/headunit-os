import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/automotive_colors.dart';
import '../providers/notification_provider.dart';
import '../models/notification_item.dart';

class DashboardNotificationsWidget extends StatelessWidget {
  const DashboardNotificationsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (context, notifProvider, _) {
        final notifications = notifProvider.notifications;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Title, Badge, and Clear All
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_rounded,
                      size: 15,
                      color: AutomotiveColors.electricCyan,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "ACTIVE NOTIFICATIONS",
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AutomotiveColors.textSecondary,
                        letterSpacing: 1.0,
                      ),
                    ),
                    if (notifications.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AutomotiveColors.electricCyan.withAlpha(40),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AutomotiveColors.electricCyan.withAlpha(120),
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          "${notifications.length}",
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AutomotiveColors.electricCyan,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (notifications.isNotEmpty)
                  InkWell(
                    onTap: () => notifProvider.clearAll(),
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        "Clear All",
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AutomotiveColors.textMuted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // Notification Feed or Empty State
            if (notifications.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(60),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AutomotiveColors.strokeSoft, width: 1.0),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      color: AutomotiveColors.nativeGreen,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "All systems nominal • No active alerts",
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AutomotiveColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: notifications.take(3).map((item) {
                  return _buildNotificationCard(context, notifProvider, item);
                }).toList(),
              ),
          ],
        );
      },
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    NotificationProvider notifProvider,
    NotificationItem item,
  ) {
    final color = item.accentColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(90),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withAlpha(80),
          width: 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon badge
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withAlpha(120), width: 1.0),
            ),
            child: Icon(
              item.icon,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),

          // Title, message & time
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AutomotiveColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item.timeAgo,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 9.5,
                        color: AutomotiveColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: AutomotiveColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Optional action button
          if (item.actionLabel != null && item.onAction != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: item.onAction,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withAlpha(35),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: color.withAlpha(130), width: 1.0),
                ),
                child: Text(
                  item.actionLabel!,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ),
          ],

          // Dismiss button
          if (item.isDismissible) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: () => notifProvider.dismissNotification(item.id),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AutomotiveColors.textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
