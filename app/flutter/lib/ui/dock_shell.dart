import 'package:material_ui/material_ui.dart';

import '../services/device_connection.dart';
import '../services/dock_settings.dart';
import '../theme/dock_theme.dart';
import 'dock_navigation_bar.dart';
import 'screens/body_screen.dart';
import 'screens/bot_screen.dart';
import 'screens/environment_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/settings_screen.dart';

/// Custom shell: lock screen as the entry state, then five destinations.
class DockShell extends StatefulWidget {
  const DockShell({
    super.key,
    required this.connection,
    required this.settings,
  });

  final DeviceConnection connection;
  final DockSettings settings;

  @override
  State<DockShell> createState() => _DockShellState();
}

class _DockShellState extends State<DockShell> {
  int _index = 0;
  bool _locked = true;

  bool get _reducedMotion =>
      widget.settings.reducedMotion ||
      (MediaQuery.maybeOf(context)?.disableAnimations ?? false);

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      HomeScreen(
        connection: widget.connection,
        onOpenBot: () => _select(1),
        onOpenEnvironment: () => _select(2),
        onLock: () => setState(() => _locked = true),
      ),
      BotScreen(
        connection: widget.connection,
        reducedMotion: _reducedMotion,
      ),
      EnvironmentScreen(connection: widget.connection),
      BodyScreen(connection: widget.connection),
      SettingsScreen(connection: widget.connection, settings: widget.settings),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: DockColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          const DockBackdrop(),
          if (_locked)
            LockScreen(
              connection: widget.connection,
              reducedMotion: _reducedMotion,
              onUnlock: () => setState(() => _locked = false),
            )
          else
            SafeArea(
              bottom: false,
              child: IndexedStack(index: _index, children: pages),
            ),
        ],
      ),
      bottomNavigationBar: _locked
          ? null
          : DockNavigationBar(index: _index, onSelect: _select),
    );
  }
}

/// Deep charcoal foundation with two restrained ambient glows.
class DockBackdrop extends StatelessWidget {
  const DockBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                DockColors.backgroundLift,
                DockColors.background,
                DockColors.shadow,
              ],
            ),
          ),
        ),
        Positioned(
          top: -180,
          right: -140,
          child: _Glow(color: DockColors.accent, size: 420, opacity: 0.13),
        ),
        Positioned(
          bottom: -220,
          left: -160,
          child: _Glow(color: DockColors.violet, size: 460, opacity: 0.09),
        ),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size, required this.opacity});

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[color.withValues(alpha: opacity), Colors.transparent],
          ),
        ),
      ),
    );
  }
}
