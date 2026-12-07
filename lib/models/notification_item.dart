import 'package:material_ui/material_ui.dart';
import '../theme/automotive_colors.dart';

enum NotificationType {
  info,
  warning,
  critical,
  success,
  projection,
  media,
  update,
}

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final IconData icon;
  final Color? customColor;
  final DateTime timestamp;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isDismissible;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    this.type = NotificationType.info,
    this.icon = Icons.info_outline_rounded,
    this.customColor,
    DateTime? timestamp,
    this.actionLabel,
    this.onAction,
    this.isDismissible = true,
  }) : timestamp = timestamp ?? DateTime.now();

  Color get accentColor {
    if (customColor != null) return customColor!;
    switch (type) {
      case NotificationType.critical:
        return AutomotiveColors.redAccent;
      case NotificationType.warning:
        return AutomotiveColors.orangeAccent;
      case NotificationType.success:
        return AutomotiveColors.nativeGreen;
      case NotificationType.projection:
        return AutomotiveColors.androidAutoColor;
      case NotificationType.media:
        return AutomotiveColors.dongleViolet;
      case NotificationType.update:
        return AutomotiveColors.electricCyan;
      case NotificationType.info:
        return AutomotiveColors.electricCyan;
    }
  }

  String get timeAgo {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds < 45) return "Just now";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    if (diff.inHours < 24) return "${diff.inHours}h ago";
    return "${diff.inDays}d ago";
  }
}
