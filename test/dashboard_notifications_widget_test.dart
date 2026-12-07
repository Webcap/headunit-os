import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:headunit_os/providers/notification_provider.dart';
import 'package:headunit_os/widgets/dashboard_notifications_widget.dart';

void main() {
  group('DashboardNotificationsWidget Tests', () {
    late NotificationProvider provider;

    setUp(() {
      provider = NotificationProvider();
    });

    testWidgets('Renders empty state message when no active notifications exist', (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<NotificationProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: DashboardNotificationsWidget(),
              ),
            ),
          ),
        ),
      );

      expect(find.text('ACTIVE NOTIFICATIONS'), findsOneWidget);
      expect(find.text('All systems nominal • No active alerts'), findsOneWidget);
      expect(find.text('Clear All'), findsNothing);
    });

    testWidgets('Renders live notifications when real system events arrive and supports dismissal', (WidgetTester tester) async {
      provider.notifyBluetoothConnected('Carl iPhone');

      await tester.pumpWidget(
        ChangeNotifierProvider<NotificationProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: DashboardNotificationsWidget(),
              ),
            ),
          ),
        ),
      );

      expect(find.text('ACTIVE NOTIFICATIONS'), findsOneWidget);
      expect(find.text('Bluetooth Connected'), findsOneWidget);
      expect(find.text('Clear All'), findsOneWidget);

      // Tap dismiss icon
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();

      expect(find.text('Bluetooth Connected'), findsNothing);
      expect(find.text('All systems nominal • No active alerts'), findsOneWidget);
    });
  });
}
