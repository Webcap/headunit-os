import 'package:flutter_test/flutter_test.dart';
import 'package:headunit_os/providers/notification_provider.dart';
import 'package:headunit_os/models/notification_item.dart';

void main() {
  group('NotificationProvider Tests', () {
    late NotificationProvider provider;

    setUp(() {
      provider = NotificationProvider();
    });

    test('Initializes with ZERO notifications (empty state)', () {
      expect(provider.hasNotifications, isFalse);
      expect(provider.count, 0);
      expect(provider.notifications, isEmpty);
    });

    test('addNotification adds notification and avoids duplicates by id', () {
      final newNotif = NotificationItem(
        id: 'test_alert',
        title: 'Tire Pressure Warning',
        message: 'Rear right tire pressure at 28 PSI',
        type: NotificationType.warning,
      );

      provider.addNotification(newNotif);
      expect(provider.count, 1);
      expect(provider.notifications.first.id, 'test_alert');

      // Adding with same id updates in-place
      final updatedNotif = NotificationItem(
        id: 'test_alert',
        title: 'Tire Pressure Restored',
        message: 'Rear right tire pressure back to 35 PSI',
        type: NotificationType.success,
      );
      provider.addNotification(updatedNotif);
      expect(provider.count, 1);
      expect(provider.notifications.first.title, 'Tire Pressure Restored');
    });

    test('dismissNotification removes specific item', () {
      provider.notifyBluetoothConnected('Carl iPhone');
      expect(provider.count, 1);

      provider.dismissNotification('bt_status');
      expect(provider.hasNotifications, isFalse);
    });

    test('clearAll removes all active notifications', () {
      provider.notifyBluetoothConnected('Carl iPhone');
      provider.notifyWifiConnected('In-Car-5G', '192.168.1.50');
      expect(provider.count, 2);

      provider.clearAll();
      expect(provider.count, 0);
      expect(provider.hasNotifications, isFalse);
    });

    test('Real events: Bluetooth, Wi-Fi, and Projection handlers', () {
      // Bluetooth
      provider.notifyBluetoothConnected('Pixel 8 Pro');
      expect(provider.notifications.first.title, 'Bluetooth Connected');
      expect(provider.notifications.first.message, contains('Pixel 8 Pro'));

      provider.notifyBluetoothDisconnected();
      expect(provider.notifications.first.title, 'Bluetooth Disconnected');

      // Wi-Fi
      provider.notifyWifiConnected('MyGarageHotspot', '192.168.4.10');
      expect(provider.notifications.first.title, 'Wi-Fi Network Connected');

      provider.notifyWifiDisconnected();
      expect(provider.notifications.first.title, 'Wi-Fi Disconnected');

      // Projection
      provider.notifyProjectionConnected('Apple CarPlay', 'iPhone 15 Pro');
      expect(provider.notifications.first.title, 'Apple CarPlay Active');

      provider.notifyProjectionDisconnected();
      expect(provider.notifications.first.title, 'Projection Disconnected');
    });

    test('Real events: Vehicle battery voltage alert updates and clears', () {
      // Low voltage (< 11.9V)
      provider.updateBatteryVoltageAlert(11.4);
      expect(provider.notifications.any((n) => n.id == 'battery_alert'), isTrue);
      expect(provider.notifications.firstWhere((n) => n.id == 'battery_alert').type, NotificationType.warning);

      // Critical voltage (< 10.8V)
      provider.updateBatteryVoltageAlert(10.2);
      expect(provider.notifications.firstWhere((n) => n.id == 'battery_alert').type, NotificationType.critical);

      // Nominal voltage (>= 12.0V)
      provider.updateBatteryVoltageAlert(14.2);
      expect(provider.notifications.any((n) => n.id == 'battery_alert'), isFalse);
    });
  });
}
