import 'package:esp_dock/main.dart';
import 'package:esp_dock/services/device_connection.dart';
import 'package:esp_dock/services/dock_settings.dart';
import 'package:esp_dock/transport/dock_transport.dart';
import 'package:esp_dock/ui/dock_navigation_bar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the lock screen opens into the five destination shell', (tester) async {
    final DeviceConnection connection = DeviceConnection(
      transportFactory: () async =>
          throw const DockTransportException('No USB device found.', code: 'no_device'),
    );
    final DockSettings settings = DockSettings();
    addTearDown(() {
      connection.dispose();
      settings.dispose();
    });

    await tester.pumpWidget(EspDockApp(connection: connection, settings: settings));
    await tester.pump();

    // Entry state: clock, connection badge and the online-offline promise.
    expect(find.text('ESP DOCK'), findsOneWidget);
    expect(find.text('Open dock'), findsOneWidget);
    expect(find.text('Disconnected'), findsOneWidget);

    await tester.tap(find.text('Open dock'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // Five destinations at most, per the design spec.
    for (final String label in <String>['Home', 'Bot', 'Room', 'Body', 'Settings']) {
      expect(
        find.descendant(
          of: find.byType(DockNavigationBar),
          matching: find.text(label),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.text('Open dock'), findsNothing);

    await tester.tap(find.descendant(
      of: find.byType(DockNavigationBar),
      matching: find.text('Room'),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('ENVIRONMENT'), findsOneWidget);
    expect(find.text('Unavailable'), findsWidgets);

    // Dispose the tree so the clock timer and face animation stop.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
