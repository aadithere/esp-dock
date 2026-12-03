import 'package:material_ui/material_ui.dart';

import 'services/device_connection.dart';
import 'services/dock_settings.dart';
import 'theme/dock_theme.dart';
import 'transport/usb_dock_transport.dart';
import 'ui/dock_shell.dart';

void main() => runApp(const EspDockApp());

class EspDockApp extends StatefulWidget {
  const EspDockApp({super.key, this.connection, this.settings});

  /// Injected in tests so no platform channel is touched.
  final DeviceConnection? connection;
  final DockSettings? settings;

  @override
  State<EspDockApp> createState() => _EspDockAppState();
}

class _EspDockAppState extends State<EspDockApp> {
  late final DockSettings _settings = widget.settings ?? DockSettings();
  late final DeviceConnection _connection = widget.connection ??
      DeviceConnection(transportFactory: UsbDockTransport.create);

  @override
  void dispose() {
    if (widget.connection == null) _connection.dispose();
    if (widget.settings == null) _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ESP Dock',
      debugShowCheckedModeBanner: false,
      theme: buildDockTheme(),
      themeMode: ThemeMode.dark,
      home: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[_connection, _settings]),
        builder: (BuildContext context, _) => DockShell(
          connection: _connection,
          settings: _settings,
        ),
      ),
    );
  }
}
