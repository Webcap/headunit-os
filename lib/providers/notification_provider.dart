import 'package:material_ui/material_ui.dart';
import '../models/notification_item.dart';

class NotificationProvider extends ChangeNotifier {
  final List<NotificationItem> _notifications = [];

  List<NotificationItem> get notifications => List.unmodifiable(_notifications);
  int get count => _notifications.length;
  bool get hasNotifications => _notifications.isNotEmpty;

  // Starts with NO hardcoded seed notifications — only real system events appear here.
  NotificationProvider();

  void addNotification(NotificationItem item) {
    // Deduplicate or update existing notification by id
    _notifications.removeWhere((n) => n.id == item.id);
    _notifications.insert(0, item);
    notifyListeners();
  }

  void dismissNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  void clearAll() {
    _notifications.clear();
    notifyListeners();
  }

  /// Real system event: Bluetooth connection status
  void notifyBluetoothConnected(String deviceName) {
    addNotification(
      NotificationItem(
        id: 'bt_status',
        title: 'Bluetooth Connected',
        message: 'Paired with $deviceName • Hands-free calling active',
        type: NotificationType.info,
        icon: Icons.bluetooth_connected_rounded,
        timestamp: DateTime.now(),
      ),
    );
  }

  void notifyBluetoothDisconnected() {
    addNotification(
      NotificationItem(
        id: 'bt_status',
        title: 'Bluetooth Disconnected',
        message: 'Audio playback source unlinked',
        type: NotificationType.warning,
        icon: Icons.bluetooth_disabled_rounded,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Real system event: Wi-Fi connection status
  void notifyWifiConnected(String ssid, String? ip) {
    addNotification(
      NotificationItem(
        id: 'wifi_status',
        title: 'Wi-Fi Network Connected',
        message: 'Connected to $ssid${ip != null ? ' ($ip)' : ''}',
        type: NotificationType.success,
        icon: Icons.wifi_rounded,
        timestamp: DateTime.now(),
      ),
    );
  }

  void notifyWifiDisconnected() {
    addNotification(
      NotificationItem(
        id: 'wifi_status',
        title: 'Wi-Fi Disconnected',
        message: 'Internet connectivity offline • Standby mode',
        type: NotificationType.info,
        icon: Icons.wifi_off_rounded,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Real system event: Projection status (CarPlay / Android Auto)
  void notifyProjectionConnected(String modeName, String deviceName) {
    addNotification(
      NotificationItem(
        id: 'projection_status',
        title: '$modeName Active',
        message: 'Projection stream running from $deviceName',
        type: NotificationType.projection,
        icon: modeName.contains('Apple') ? Icons.phone_iphone_rounded : Icons.phone_android_rounded,
        timestamp: DateTime.now(),
      ),
    );
  }

  void notifyProjectionDisconnected() {
    addNotification(
      NotificationItem(
        id: 'projection_status',
        title: 'Projection Disconnected',
        message: 'Phone projection session ended',
        type: NotificationType.info,
        icon: Icons.phonelink_erase_rounded,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Real system event: Software update notification
  void notifyUpdateAvailable(String version, {VoidCallback? onInstall}) {
    addNotification(
      NotificationItem(
        id: 'update_alert',
        title: 'Software Update Ready',
        message: 'HeadUnit OS $version is available for installation.',
        type: NotificationType.update,
        icon: Icons.system_update_rounded,
        actionLabel: 'Install',
        onAction: onInstall,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Real system event: Vehicle battery voltage alert
  void updateBatteryVoltageAlert(double voltage) {
    if (voltage <= 0.0) return;

    if (voltage < 10.8) {
      addNotification(
        NotificationItem(
          id: 'battery_alert',
          title: 'Critical Battery: ${voltage.toStringAsFixed(1)}V',
          message: 'Severe undervoltage! Start engine or connect charger.',
          type: NotificationType.critical,
          icon: Icons.battery_alert_rounded,
          isDismissible: false,
          timestamp: DateTime.now(),
        ),
      );
    } else if (voltage < 11.9) {
      addNotification(
        NotificationItem(
          id: 'battery_alert',
          title: 'Low Battery Voltage: ${voltage.toStringAsFixed(1)}V',
          message: 'Voltage below 11.9V. Alternator charging advised.',
          type: NotificationType.warning,
          icon: Icons.battery_saver_rounded,
          isDismissible: true,
          timestamp: DateTime.now(),
        ),
      );
    } else {
      // Voltage is nominal -> clear any existing battery alerts
      if (_notifications.any((n) => n.id == 'battery_alert')) {
        _notifications.removeWhere((n) => n.id == 'battery_alert');
        notifyListeners();
      }
    }
  }

  /// Real system event: USB storage/hotplug event
  void notifyUsbDeviceAttached(String deviceName) {
    addNotification(
      NotificationItem(
        id: 'usb_event',
        title: 'USB Device Attached',
        message: '$deviceName recognized by system',
        type: NotificationType.info,
        icon: Icons.usb_rounded,
        timestamp: DateTime.now(),
      ),
    );
  }
}
